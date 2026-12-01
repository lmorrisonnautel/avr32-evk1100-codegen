#!/bin/bash
# Build the EVK1100 demo inside a toolchain image. OPT and LABEL come from
# the environment. Objects stay in the container; size listings are written
# under /work/out so the host can compare them.
set -euo pipefail

: "${OPT:?OPT is O0, O2, or Os}"
: "${LABEL:?LABEL names the compiler, for example 4.4.7}"

case $OPT in
  O0) flags="-O0 -ffunction-sections -fdata-sections" ;;
  O2) flags="-O2 -ffunction-sections -fdata-sections" ;;
  Os) flags="-Os -ffunction-sections -fdata-sections" ;;
  *) echo "build-one: OPT must be O0, O2, or Os" >&2; exit 1 ;;
esac

root=/work
# shellcheck disable=SC1091
source "$root/sources.list"
src=$root/src/FreeRTOS
if [[ ! -d $src/$demo ]]; then
  echo "build-one: missing $src/$demo" >&2
  exit 1
fi

tree=/tmp/freertos
rm -rf "$tree"
mkdir -p "$tree"
tar -C "$src" --exclude .git -cf - . | tar -C "$tree" -xf -
demo_dir=$tree/$demo

# The Atmel makefile lists each .d file as a prerequisite and does not
# create it. A stub lets the first compile produce the real dependency.
find "$tree" -type f \( -name '*.c' -o -name '*.S' \) -print0 |
  while IFS= read -r -d '' source; do
    touch "${source%.*}.d"
  done

# The 2007 makefile passes -march=uc. GCC 4.4.7 reads that as ucr1, while
# -mpart=uc3a0512 selects ucr2, and the two flags then conflict. ucr2 is
# the architecture that part already implies. The force-included header
# restores the pin and INTC names that header pack 6.2 renamed, and
# -I/work/compat supplies the Newlib helpers this image does not ship.
echo "build-one: $LABEL $OPT ($flags)"
make -C "$demo_dir" ARCH=ucr2 OPTIMIZATION="$flags" \
  CPP_EXTRA_FLAGS="-include /work/compat/uc3-header-names.h -I/work/compat"

out=$root/out/${LABEL}-${OPT}
mkdir -p "$out"
cp "$demo_dir/$elf" "$out/$elf"
avr32-size -A "$out/$elf" > "$out/image-size.txt"
avr32-nm -S -P "$out/$elf" > "$out/nm.txt"

# Project objects only. The linked image also contains newlib and libgcc,
# which each compiler built for itself. -ffunction-sections puts each
# function in .text.<name>, so those sections count as project text too.
: > "$out/objects.txt"
while IFS= read -r -d '' obj; do
  rel=${obj#"$tree/"}
  text=$(avr32-size -A "$obj" | awk '
    $1 == ".text" || substr($1, 1, 6) == ".text." { sum += $2 }
    END { print sum + 0 }
  ')
  printf '%s %s\n' "$text" "$rel" >> "$out/objects.txt"
done < <(find "$tree" -type f -name '*.o' -print0)

avr32-gcc --version | head -n 1 > "$out/compiler.txt"
echo "build-one: wrote $out"
