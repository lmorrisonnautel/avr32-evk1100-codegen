#!/bin/bash
# Download the pinned ASF commit. The sources are not stored in this repo.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck disable=SC1091
source "$root/sources.list"

dest=$root/src/asf
paths=(
  avr32/boards
  avr32/drivers/flashc
  avr32/drivers/gpio
  avr32/drivers/intc
  avr32/drivers/pm
  avr32/drivers/tc
  avr32/drivers/usart
  avr32/utils
  common/boards
  common/utils
  thirdparty/freertos/demo/avr32_uc3_example
  thirdparty/freertos/demo/common
  thirdparty/freertos/freertos-7.0.0
)

if [[ -d $dest/.git ]]; then
  got=$(git -C "$dest" rev-parse HEAD)
  if [[ $got == "$commit" && -d $dest/$demo ]]; then
    echo "fetch: $name $tag already at $commit"
    exit 0
  fi
  echo "fetch: $dest is ${got:-missing}, expected $commit" >&2
  exit 1
fi

mkdir -p "$root/src"
git clone --filter=blob:none --sparse --depth 1 "$url" "$dest"
got=$(git -C "$dest" rev-parse HEAD)
if [[ $got != "$commit" ]]; then
  git -C "$dest" fetch --depth 1 origin "$commit"
  git -C "$dest" checkout --detach "$commit"
fi
git -C "$dest" sparse-checkout set --cone "${paths[@]}"
got=$(git -C "$dest" rev-parse HEAD)
if [[ $got != "$commit" ]]; then
  echo "fetch: $tag resolved to $got, expected $commit" >&2
  exit 1
fi
if [[ ! -d $dest/$demo ]]; then
  echo "fetch: missing $dest/$demo" >&2
  exit 1
fi
echo "fetch: $name $tag at $commit"
