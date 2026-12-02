#!/bin/bash
# Build the ASF EVK1100 FreeRTOS example inside a toolchain image. OPT and
# LABEL come from the environment. Objects stay in the container; size
# listings are written under /work/out so the host can compare them.
set -euo pipefail

: "${OPT:?OPT is O0, O2, or Os}"
: "${LABEL:?LABEL names the compiler, for example 4.4.7}"

case $OPT in
  O0) level=0 ;;
  O2) level=2 ;;
  Os) level=s ;;
  *) echo "build-one: OPT must be O0, O2, or Os" >&2; exit 1 ;;
esac

root=/work
# shellcheck disable=SC1091
source "$root/sources.list"
src=$root/src/asf
if [[ ! -d $src/$demo ]]; then
  echo "build-one: missing $src/$demo" >&2
  exit 1
fi

tree=/tmp/asf
rm -rf "$tree"
mkdir -p "$tree"
tar -C "$src" --exclude .git -cf - . | tar -C "$tree" -xf -
demo_dir=$tree/$demo

# The common ASF makefile adds -mno-cond-exec-before-reload. GCC 4.4.7
# accepts that option. GCC 4.9.4 does not define it. Removing the line
# gives both images the same flags.
makefile=$tree/avr32/utils/make/Makefile.avr32.in
grep -q mno-cond-exec-before-reload "$makefile"
sed -i '/mno-cond-exec-before-reload/d' "$makefile"

# -flto belongs on the compile lines and on the gcc link line. Putting it
# in LDFLAGS from the make command line would replace -Wl,-e,_trampoline.
# The section flags are already on the compile lines. GCC 4.9's lto-wrapper
# drops that saved copy, and forwards a Common option only when the gcc
# link line repeats it. --gc-sections then sees one section per function.
if [[ ${LTO:-0} == 1 ]]; then
  grep -q -- '-ffunction-sections -fdata-sections' "$makefile"
  grep -q -- '-Wl,--gc-sections' "$makefile"
  sed -i 's/-ffunction-sections -fdata-sections/-ffunction-sections -fdata-sections -flto/' "$makefile"
  sed -i 's/-Wl,--gc-sections/-ffunction-sections -fdata-sections -flto -Wl,--gc-sections/' "$makefile"
  grep -q -- '-flto' "$makefile"
fi

echo "build-one: $LABEL $OPT (-O$level) LTO=${LTO:-0}"
out=$root/out/${LABEL}-${OPT}
mkdir -p "$out"
# Keep the recipe. --linkrelax and --relax are added by the compiler
# spec, and the log is the only record of whether this build passed them.
make -C "$demo_dir" BUILD_OPTIMIZATION="$level" V=1 2>&1 | tee "$out/build.log"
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

# Linker relaxation evidence. The linked ELF no longer has the
# relocations, and its e_flags word does not record whether inputs were
# marked relaxable. EF_AVR32_LINKRELAX is bit 0 of an object's flags.
# R_AVR32_CPCALL is the reloc the relaxer rewrites to rcall.
{
  echo "=== recipe ==="
  echo "linkrelax lines: $(grep -c -- '--linkrelax' "$out/build.log" || true)"
  echo "--relax lines, including those inside --linkrelax: $(grep -c -- '--relax' "$out/build.log" || true)"
  echo "--- lines that mention relax or the link ---"
  grep -n -E -- '--linkrelax|--relax|avr32-ld|'"$elf" "$out/build.log" || true
  echo
  echo "=== project objects ==="
  while IFS= read -r -d '' obj; do
    rel=${obj#"$tree/"}
    flags=$(avr32-readelf -h "$obj" | awk '/Flags:/ { print; exit }')
    echo "$rel"
    echo "  $flags"
    avr32-readelf -rW "$obj" | awk '
      $3 ~ /^R_AVR32_/ { count[$3]++ }
      END {
        for (t in count)
          printf "  %6d %s\n", count[t], t
      }
    ' | sort -k2
  done < <(find "$tree" -type f -name '*.o' -print0)
  echo
  echo "=== toolchain startup objects ==="
  flags=(-march=ucr2 -mpart=uc3a0512)
  for name in crt0.o crti.o crtn.o crtbegin.o crtend.o; do
    path=$(avr32-gcc "${flags[@]}" -print-file-name="$name")
    echo "$name $path"
    if [[ -f $path ]]; then
      avr32-readelf -h "$path" | awk '/Flags:/ { print "  " $0; exit }'
    fi
  done
} > "$out/relax.txt"

avr32-gcc --version | head -n 1 > "$out/compiler.txt"

# Real listings from this image's objdump. The objects are the ones whose
# text moved between the two compilers; the ELF listing includes the
# newlib and libgcc functions this link actually pulled in.
dis=$out/dis
mkdir -p "$dis"
avr32-objdump -d "$out/$elf" > "$dis/image.dis"
while IFS= read -r -d '' obj; do
  base=$(basename "$obj")
  case $base in
    port.o|flop.o|tasks.o|usart.o|flashc.o|serial.o|queue.o|pm.o|pm_conf_clocks.o|AltQTest.o|GenQTest.o)
      avr32-objdump -d "$obj" > "$dis/$base.dis"
      ;;
  esac
  case $base in
    main.o|usart.o)
      avr32-objdump -dr "$obj" > "$dis/$base.rel.dis"
      avr32-readelf -rW "$obj" > "$dis/$base.rel.txt"
      ;;
  esac
done < <(find "$tree" -type f -name '*.o' -print0)

# The precompiled libraries do not depend on the demo's optimization.
if [[ $OPT == Os ]]; then
  libout=$root/out/${LABEL}-libs
  mkdir -p "$libout/dis"
  flags=(-march=ucr2 -mpart=uc3a0512)
  avr32-gcc "${flags[@]}" -print-multi-directory > "$libout/multidir.txt"
  for name in libgcc.a libc.a libm.a; do
    path=$(avr32-gcc "${flags[@]}" -print-file-name="$name")
    printf '%s\n' "$path" > "$libout/$name.path"
    if [[ -f $path ]]; then
      avr32-nm -A -S -P --defined-only "$path" > "$libout/$name.nm"
    else
      echo "build-one: missing $name ($path)" >&2
    fi
  done
  libgcc=$(avr32-gcc "${flags[@]}" -print-file-name=libgcc.a)
  if [[ -f $libgcc ]]; then
    avr32-objdump -d "$libgcc" > "$libout/dis/libgcc.dis"
  fi
  libc=$(avr32-gcc "${flags[@]}" -print-file-name=libc.a)
  if [[ -f $libc ]]; then
    members=$(mktemp -d)
    while IFS= read -r member; do
      case $member in
        *malloc*|*realloc*|*dtoa*|*vfprintf*)
          stem=$(basename "$member" .o)
          ( cd "$members" && avr32-ar x "$libc" "$member" )
          avr32-objdump -d "$members/$member" > "$libout/dis/$stem.dis"
          ;;
      esac
    done < <(avr32-ar t "$libc")
    rm -rf "$members"
  fi
fi

echo "build-one: wrote $out"
