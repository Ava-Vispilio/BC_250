# Write the CachyOS ISO to the SanDisk stick

This procedure writes `cachyos-desktop-linux-261123.iso` to a USB stick with the media name `SanDisk 3.2Gen1`. Do this procedure on a Mac.

Do not write the image to an internal disk. The write command erases the selected disk.

`write-sandisk.sh` stops `diskarbitrationd` during the write. That pause stops macOS disk arbitration for the whole machine. If the script stops before the end, start `diskarbitrationd` again.

The ISO is not in this repository.

## Before you start

1. Download the ISO. Read `write-iso.md` for the download source and the checksum.
2. Make sure that the ISO size is `3230695424` bytes.
3. Make sure that the SHA256 value is `bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec`.
4. Connect only the SanDisk stick that you will erase.
5. Enter `diskutil list external`.
6. Make sure that one external disk has the media name `SanDisk 3.2Gen1`.
7. Make sure that the disk size is 30.8 GB.
8. If the media name or the size is different, stop. Edit the checks in `write-sandisk.sh`, or use `write-iso.md`.

## Write and compare the image

The script finds the SanDisk disk, unmounts it, writes the ISO, and compares the stick with the file.

1. Make sure that the ISO path in `write-sandisk.sh` points to the ISO file.
2. Enter `sudo bash bios-flash/write-sandisk.sh`.
3. Wait until the script prints `VERIFY_OK` and `DONE`.
4. If the script stops after it prints `STEP pause-arbitration`, enter `sudo killall -CONT diskarbitrationd`.
5. Eject the stick before you remove it.

`cmp` prints nothing when the bytes match. Then the script prints `VERIFY_OK`.
