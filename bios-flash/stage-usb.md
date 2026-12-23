# Prepare the BIOS flash USB stick

This procedure copies the flash tools and the BIOS images to a FAT32 USB stick. A BIOS image is the firmware file for the board. Do this procedure on a Mac.

The third-party files are not in this repository. Download them first.

## Files that you need

1. Download `BC250_3.00_CHIPSETMENU.ROM` from https://gitlab.com/TuxThePenguin0/bc250-bios/.
2. Download `BC250_3.00.ROM` from the same GitLab project.
3. Download `4U12G BIOS Update.zip` from https://github.com/kenavru/BC-250.
4. Put the two ROM files in `bios-flash/`.
5. Extract the zip file into `bios-flash/zip-extract/`.

## Make sure that the downloads are correct

SHA256 is a checksum. Use it to make sure that a file is the published file.

| File | SHA256 |
|---|---|
| `BC250_3.00.ROM` | `07595ca3aecf8a4caa28a397b5298f3946a1b769f87b16f67adc369c3f69045c` |
| `BC250_3.00_CHIPSETMENU.ROM` | `48fbe5d366e6a56e2fdffdca848426216ba1f083610dab63db89d2f4e6c940b5` |

1. Enter `shasum -a 256` and the file name.
2. If a checksum is different, stop. Do not flash that file.

The zip file contains `Robin5.00`. That file is stock P5.00. Do not flash it for this procedure. The checksum of that P5.00 file is `0d6f136cb120cf3b2de26d5c4d7f255604fdbf4b9442af5ba55419b95b89aa82`.

## Copy the files to the stick

The volume name in `stage-usb.sh` is `BC250`. The script writes `STEPS.txt` to the stick.

1. Format the USB stick as FAT32.
2. Set the volume name to `BC250`.
3. Make sure that `/Volumes/BC250` exists.
4. If the volume name is different, change `DEST` in `stage-usb.sh`.
5. From the repository root, enter `bash bios-flash/stage-usb.sh`.
6. Make sure that the script prints `OK`.

The script copies these items to the root of the stick:

- `AfuEfix64.efi`
- `Flash.nsh`
- `amdvbflash.efi`
- `EFI/`
- `Robin5.00` (this name is the modded P3.00 image, not P5.00)
- `BC250_3.00.ROM`
- `STEPS.txt`

## Flash the board

Do not remove power during the flash. A power loss can brick the board.

1. Unplug the NVMe drive and all other drives.
2. Insert the USB stick.
3. Power on the board.
4. If the board does not show the EFI shell, press Del and select the USB stick.
5. At `Shell>`, enter `map -r`.
6. Enter `blk0:`.
7. If `blk0:` is not in the map, use the `fsN:` name for this stick.
8. Back up the stock BIOS before you flash. Enter `AfuEfix64.efi STOCK-P300-BACKUP.ROM "/O"`.
9. Enter `AfuEfix64.efi STOCK-P300-BACKUP.ROM /D`.
10. Enter `Flash.nsh`.
11. Wait until the board reboots.
12. Switch the PSU off.
13. Remove the USB stick.
14. Copy `STOCK-P300-BACKUP.ROM` off the stick. Keep that file private.

## Clear CMOS and set the firmware configuration

If you skip the CMOS clear, the new configuration will not stay saved.

1. Unplug the PSU.
2. Remove the CR2032 battery for 60 seconds or more.
3. Press the power button 5 times.
4. Install the battery.
5. Boot the board.
6. Press Del to open setup.
7. Make sure that the clock is wrong. A wrong clock shows that the CMOS clear worked.
8. Set Integrated Graphics Controller to Forces.
9. Set UMA Mode to UMA_SPECIFIED.
10. Set UMA Frame Buffer Size to 512M.
11. Set IOMMU to Disabled.
12. Set Boot Mode to UEFI.
13. Press F10 to save and exit.

## Roll back to stock P3.00

1. Boot the same USB stick to the EFI shell.
2. Enter `blk0:`.
3. Enter `AfuEfix64.efi BC250_3.00.ROM /p /b /n /k /x /rlc:e`.
4. Wait until the board reboots.
