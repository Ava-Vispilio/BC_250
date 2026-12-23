# Write the CachyOS ISO to a USB stick

This procedure writes a CachyOS installer image to a USB stick. An ISO is a disk image file. Do this procedure on a Mac.

Do not write the image to an internal disk. The write command erases the selected disk.

The ISO is not in this repository. The file is about 3 GB.

## Get the ISO

1. Download the KDE ISO from https://cachyos.org/download.
2. Put the ISO in `bios-flash/`, or write down the full path of the file.
3. If you use `cachyos-desktop-linux-261123.iso`, make sure that the SHA256 value is `bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec`.
4. Enter `shasum -a 256` and the ISO path.
5. If the checksum is different, stop. Download the ISO again.

## Identify the USB stick

`write-iso.sh` uses `/dev/disk4` and the media name `TransMemory`. Those values match one Mac and one stick. The disk number on a different Mac can be different.

1. Connect the USB stick.
2. Enter `diskutil list`.
3. Find the external disk for the stick.
4. Write down the disk identifier, for example `disk4`.
5. Enter `diskutil info` and that identifier.
6. Make sure that the media name and the size match the USB stick.
7. If `write-iso.sh` has a different disk number or media name, edit those two values before you continue.

## Write the image

The script unmounts the disk and writes the ISO to the raw device. The raw device name starts with `rdisk`.

1. Make sure that the ISO path in `write-iso.sh` points to the ISO file.
2. Enter `sudo bash bios-flash/write-iso.sh`.
3. Wait until the script prints `WRITE_OK`.
4. If macOS mounts the stick again, eject it before you remove it.

## Manual write, if you do not use the script

Replace `diskN` with the identifier from `diskutil list`. Replace the ISO path with your file path.

1. Enter `diskutil unmountDisk /dev/diskN`.
2. Enter `sudo dd if=PATH-TO-ISO of=/dev/rdiskN bs=4m`.
3. Wait until `dd` finishes.
4. Enter `diskutil eject /dev/diskN`.
