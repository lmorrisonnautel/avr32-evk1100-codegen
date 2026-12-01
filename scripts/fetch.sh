#!/bin/bash
# Download the pinned FreeRTOS tag. The sources are not stored in this repo.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck disable=SC1091
source "$root/sources.list"

dest=$root/src/FreeRTOS
if [[ -d $dest/.git ]]; then
  got=$(git -C "$dest" rev-parse HEAD)
  if [[ $got == "$commit" ]]; then
    echo "fetch: $name $tag already at $commit"
    exit 0
  fi
  echo "fetch: $dest is $got, expected $commit" >&2
  exit 1
fi

mkdir -p "$root/src"
git clone --depth 1 --branch "$tag" "$url" "$dest"
got=$(git -C "$dest" rev-parse HEAD)
if [[ $got != "$commit" ]]; then
  echo "fetch: $tag resolved to $got, expected $commit" >&2
  exit 1
fi
echo "fetch: $name $tag at $commit"
