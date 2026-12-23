#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
MEDIA=$(diskutil info disk4 | awk -F': +' '/Device \/ Media Name/{print $2}')
echo "media=$MEDIA"
test "$MEDIA" = "TransMemory"
diskutil unmountDisk /dev/disk4
dd if="$ROOT/cachyos-desktop-linux-261123.iso" of=/dev/rdisk4 bs=4m
sync
diskutil eject /dev/disk4
echo WRITE_OK
