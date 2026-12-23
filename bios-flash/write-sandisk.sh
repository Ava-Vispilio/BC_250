#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
ISO="$ROOT/cachyos-desktop-linux-261123.iso"
LOG="$ROOT/write-sandisk.log"
exec > >(tee -a "$LOG") 2>&1
echo "START $(date)"
test "$(stat -f%z "$ISO")" = "3230695424"
DISK=""
for d in $(diskutil list external | awk '/^\/dev\/disk/{print $1}'); do
  name=$(diskutil info "$d" | awk -F': +' '/Device \/ Media Name/{print $2}')
  echo "SEEN $d -> $name"
  if [ "$name" = "SanDisk 3.2Gen1" ]; then DISK="$d"; fi
done
test -n "$DISK"
SIZE=$(diskutil info "$DISK" | awk -F': +' '/^   Disk Size/{print $2}')
echo "USING $DISK SIZE=$SIZE"
echo "$SIZE" | grep -q "30.8 GB"
echo "STEP unmount"
diskutil unmountDisk force "$DISK"
echo "STEP pause-arbitration"
killall -STOP diskarbitrationd
trap 'echo STEP resume-arbitration; killall -CONT diskarbitrationd' EXIT
echo "STEP dd"
dd if="$ISO" of="/dev/r${DISK#/dev/}" bs=4m status=progress
echo "STEP sync"
sync
echo "STEP cmp"
cmp -n "$(stat -f%z "$ISO")" "$ISO" "/dev/r${DISK#/dev/}"
echo VERIFY_OK
echo "STEP eject"
diskutil eject "$DISK" || true
echo "DONE $(date)"
