#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/zip-extract/4U12G BIOS Update/BIOS EFI"
DEST="/Volumes/BC250"
test -d "$DEST"
cp "$SRC/AfuEfix64.efi" "$SRC/Flash.nsh" "$SRC/amdvbflash.efi" "$DEST/"
cp -R "$SRC/EFI" "$DEST/"
cp "$ROOT/BC250_3.00_CHIPSETMENU.ROM" "$DEST/Robin5.00"
cp "$ROOT/BC250_3.00.ROM" "$DEST/BC250_3.00.ROM"
cat > "$DEST/STEPS.txt" << 'TXT'
BC-250 Phase 1 — modded P3.00 chipset-menu flash
Do this with the NVMe unplugged. Do not power off during the flash.

1. Boot the stick. Spam Del if needed and pick the USB.
2. At Shell> type:
     map -r
     blk0:
   If blk0: is not listed, use the fsN: entry that shows this stick (often fs0:).
3. Back up the stock BIOS BEFORE flashing:
     AfuEfix64.efi STOCK-P300-BACKUP.ROM /O
     AfuEfix64.efi STOCK-P300-BACKUP.ROM /D
4. Flash:
     Flash.nsh
   Wait. It reboots itself. Then power off and pull this stick.
5. CMOS clear: PSU unplugged, CR2032 out for 60 seconds, press the power button 5 times, battery back in, boot.
6. Spam Del. Confirm the clock is wrong (clear worked), then set:
     Chipset > GFX: Integrated Graphics = Forces
                    UMA Mode = UMA_SPECIFIED
                    UMA Frame Buffer Size = 512M
     Advanced > CPU: IOMMU = Disabled
     Boot: Boot Mode = UEFI
     F10 save.

Robin5.00 on this stick is modded P3.00 (chipset menu), not P5.00.
BC250_3.00.ROM is stock P3.00. Flash.nsh will not touch it.
To roll back later, from this shell:
     AfuEfix64.efi BC250_3.00.ROM /p /b /n /k /x /rlc:e
TXT
sync
find "$DEST" -print
echo "==== HASHES ===="
shasum -a 256 "$DEST/Robin5.00" "$DEST/BC250_3.00.ROM"
python3 - << 'PY'
import hashlib, pathlib
p = pathlib.Path("/Volumes/BC250/Robin5.00")
h = hashlib.sha256(p.read_bytes()).hexdigest()
assert h == "48fbe5d366e6a56e2fdffdca848426216ba1f083610dab63db89d2f4e6c940b5", h
s = pathlib.Path("/Volumes/BC250/BC250_3.00.ROM")
hs = hashlib.sha256(s.read_bytes()).hexdigest()
assert hs == "07595ca3aecf8a4caa28a397b5298f3946a1b769f87b16f67adc369c3f69045c", hs
assert p.stat().st_size == 16777216
print("OK")
PY
