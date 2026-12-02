#!/bin/bash
# Fetch ASF, build the EVK1100 FreeRTOS example with the published images,
# then again with -flto, and write out/report.md. A size change does not
# fail the run. A missing ELF from the plain 4.4.7, 4.9.4, or 6.5.0 build
# does. An -flto batch records a compiler refusal in the report.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
registry=${AVR32_REGISTRY:-ghcr.io/lmorrisonnautel/avr32-gnu-toolchain}

bash "$root/scripts/fetch.sh"
rm -rf "$root/out"
mkdir -p "$root/out"

build() {
  local tag=$1
  local label=$2
  local lto=${3:-0}
  local image=$registry:$tag
  docker pull "$image"
  local opt status=0
  for opt in O0 O2 Os; do
    if ! docker run --rm \
      -v "$root:/work" \
      -e OPT="$opt" \
      -e LABEL="$label" \
      -e LTO="$lto" \
      --entrypoint /bin/bash \
      "$image" \
      /work/scripts/build-one.sh
    then
      status=1
    fi
  done
  return $status
}

build 3.4.3.820 4.4.7
build gcc-4.9 4.9.4
if ! build gcc-4.9 4.9.4-lto 1; then
  echo "run: GCC 4.9 -flto batch did not produce an ELF"
fi
build gcc-6.5 6.5.0
if ! build gcc-6.5 6.5.0-lto 1; then
  echo "run: GCC 6.5 -flto batch did not produce an ELF"
fi
python3 "$root/scripts/compare.py"
echo "run: wrote $root/out/report.md"
