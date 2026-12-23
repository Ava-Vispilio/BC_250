# BC-250 install log — through CachyOS on the desktop

Record of the commands that finished on this board, through the llama.cpp server in section 11.

Starting point: the board was already booting, cooled by a Delta server fan, with stock BIOS **P3.00**. The flash stick was a FAT32 volume whose root listing is in the first `ls` below. `Robin5.00` on that stick was the modded P3.00 chipset-menu image. `BC250_3.00.ROM` was the published stock image and was not the file `Flash.nsh` writes.

---

## 1. Boot the EFI shell

In the BIOS boot override menu, choose **UEFI: TOSHIBA TransMemory**.

That boots `\EFI\BOOT\Bootx64.efi` from the stick and lands on the yellow `Shell>` prompt.

```text
EFI Shell version 2.60 [5.13]
Current running mode 1.1.2
```

### `map -r`

Rescans devices and prints the map. `blk0` and `fs0` are the same USB hard disk. `blk1` is the raw USB device and is not used.

```text
Shell> map -r
Device mapping table
  fs0    :Removable HardDisk - Alias hd14e0b blk0
       PciRoot(0x0)/Pci(0x12,0x2)/USB(0x4,0x0)/HD(1,MBR,0x00000000,0x800,0x1CE4000)
  blk0   :Removable HardDisk - Alias hd14e0b fs0
       PciRoot(0x0)/Pci(0x12,0x2)/USB(0x4,0x0)/HD(1,MBR,0x00000000,0x800,0x1CE4000)
  blk1   :Removable BlockDevice - Alias (null)
       PciRoot(0x0)/Pci(0x12,0x2)/USB(0x4,0x0)
  hd14e0b:Removable HardDisk - Alias fs0 blk0
       PciRoot(0x0)/Pci(0x12,0x2)/USB(0x4,0x0)/HD(1,MBR,0x00000000,0x800,0x1CE4000)
```

### `blk0:`

Switches the shell onto that USB filesystem. The prompt changes to `blk0:\>`.

### `ls`

Lists the stick. Both ROM files are 16,777,216 bytes.

```text
blk0:\> ls
Directory of: blk0:\

12/09/26  12:36a                  52  Flash.nsh
12/09/26  12:36a             235,680  amdvbflash.efi
12/09/26  12:36a               1,143  STEPS.txt
12/09/26  12:36a          16,777,216  Robin5.00
12/09/26  12:36a             569,072  AfuEfix64.efi
12/09/26  12:36a          16,777,216  BC250_3.00.ROM
12/09/26  12:36a  <DIR>          8,192  EFI
               6 File(s)  34,360,379 bytes
               1 Dir(s)
```

---

## 2. Back up the stock BIOS

The shell treats a bare `/O` as a path. The quotes make AFU receive the switch.

### `AfuEfix64.efi STOCK-P300-BACKUP.ROM "/O"`

Reads the BIOS chip and writes `STOCK-P300-BACKUP.ROM` on the stick. AFU is version **5.14.02.0026**. The run ends with:

```text
Reading flash ............................ done
Process completed.
```

### `AfuEfix64.efi STOCK-P300-BACKUP.ROM /D`

Checks that file. It reads the chip again and does not program it.

```text
blk0:\> AfuEfix64.efi STOCK-P300-BACKUP.ROM /D
+---------------------------------------------------------------------------+
|               AMI Firmware Update Utility v5.14.02.0026                   |
|      Copyright (c) 1985-2021, American Megatrends International LLC.      |
|         All rights reserved. Subject to AMI licensing agreement.          |
+---------------------------------------------------------------------------+

Reading flash ............................ Done
- FFS Checksums .......................... Pass
- Check RomLayout ........................ Pass
- ROM File Capsule Header checking.. Fail
- ROM File Size checking ................. Pass
- ROM ID Checking ........................ Pass
- ROM File Verification Status ........... Pass

Process completed.
```

The capsule-header line prints `Fail` on a raw chip dump. Size, ROM ID, checksums, and the verification status are `Pass`.

### `ls STOCK-P300-BACKUP.ROM`

Confirms the backup is a full 16 MB image.

```text
blk0:\> ls STOCK-P300-BACKUP.ROM
Directory of: blk0:\

12/08/26  04:54p          16,777,216  STOCK-P300-BACKUP.ROM
               1 File(s)     16,777,216 bytes
               0 Dir(s)
```

The backup stayed off this repository. The other 15 MB match the published stock P3.00 image. The 30,580 bytes that differ are all in the first megabyte.

---

## 3. Flash the modded P3.00 image

### `Flash.nsh`

Runs the two lines in that file: program `Robin5.00`, then reset the machine.

```text
AfuEfix64.efi Robin5.00 /p /b /n /k /x /rlc:e
reset
```

Leave the power connected until the board reboots on its own. After that reboot, switch the PSU off and remove the stick.

The next screen is Aptio Setup. The version line stays **P3.00**, and the top menu includes **Chipset**.

```text
BIOS Version          P3.00
Build Date            12/09/2021
Processor Type        AMD BC-250
Total Memory          16 GB
System Date           [Tue 12/08/2026]
System Time           [17:05:38]
System Language       [English]
```

On this boot the date was still the current date, so CMOS had not been cleared yet. Leave setup with **ESC** before clearing it.

---

## 4. Clear CMOS and set the firmware options

PSU off. CR2032 battery out for at least 60 seconds. Press the power button 5 times. Battery back in. Boot, and spam **Del**.

Then set:

```text
Chipset → GFX Configuration:
  Integrated Graphics Controller = Forces
  UMA Mode                       = UMA_SPECIFIED
  UMA Frame Buffer Size          = 512M

Advanced → CPU Configuration:
  IOMMU = Disabled

Boot:
  Boot Mode = UEFI
```

**F10** saves and exits. These values were saved on this board before the installer was written.

---

## 5. Write the CachyOS installer

Image: `cachyos-desktop-linux-261123.iso`  
Size: `3230695424` bytes  
SHA256: `bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec`

The stick that completed this write was a **SanDisk 3.2Gen1**, 30.8 GB, at `/dev/disk4`. The command was run from Terminal on the Mac:

```bash
sudo bash bios-flash/write-sandisk.sh
```

The script checks the device name, unmounts it, pauses disk scanning, writes the image to the raw device, compares the stick with the file, then ejects.

```text
START Wed  9 Dec 2026 01:24:12 +08
SEEN /dev/disk4 -> SanDisk 3.2Gen1
USING /dev/disk4 SIZE=30.8 GB (30784094208 Bytes) (exactly 60125184 512-Byte-Units)
STEP unmount
Forced unmount of all volumes on disk4 was successful
STEP pause-arbitration
STEP dd
770+1 records in
770+1 records out
3230695424 bytes transferred in 112.637654 secs (28682197 bytes/sec)
STEP sync
STEP cmp
VERIFY_OK
STEP eject
```

`dd` uses `bs=4m status=progress`. The progress counter reaches `3230695424` bytes, about 29 MB/s on this stick. `cmp` prints nothing when the bytes match, and the script then prints `VERIFY_OK`.

After `diskutil eject /dev/disk4`:

```text
Disk /dev/disk4 ejected
```

---

## 6. Install

NVMe installed. Boot the SanDisk. Installer choices on this machine:

| Screen | Choice |
|---|---|
| Desktop | KDE Plasma |
| Filesystem | btrfs |
| Default kernel | `linux-cachyos` **7.3.5-2** |
| Fallback kernel | `linux-cachyos-lts` |
| Bootloader | Limine |

The kernel version was read in a live-session terminal with:

```bash
pacman -Si linux-cachyos linux-cachyos-lts | grep -E '^(Name|Version)'
```

The `Version` under `linux-cachyos` was `7.3.5-2`.

The install finished and booted to the KDE desktop.

---

## 7. First boot

On the installed system:

```bash
sudo systemctl enable --now sshd
sudo pacman -Syu
```

`enable --now` starts SSH and starts it again on every boot. `pacman -Syu` upgrades every installed package. After that upgrade the installed kernels are:

```text
linux-cachyos 7.3.8-1
linux-cachyos-lts 6.18.67-1
```

`uname -r` prints `7.3.8-1-cachyos`. `systemctl is-active sshd` prints `active`, and `systemctl is-enabled sshd` prints `enabled`.

CachyOS turns on ufw during install and denies incoming connections, so port 22 stayed closed until this rule:

```bash
sudo ufw allow 22/tcp
```

That allows TCP port 22 through ufw. A login from the Mac to `user@192.0.2.10` then succeeds. Limine is installed (`/usr/bin/limine`).

---

## 8. Static Ethernet address

The machine was on DHCP at `192.0.2.10/24` via `enp4s0` (`Wired connection 1`), gateway and DNS `192.0.2.1`. This sets a manual address on that connection:

```bash
sudo nmcli connection modify "Wired connection 1" ipv4.method manual ipv4.addresses 192.0.2.20/24 ipv4.gateway 192.0.2.1 ipv4.dns 192.0.2.1 ipv6.method auto && sudo nmcli connection up "Wired connection 1"
```

`connection modify` stores the address. `connection up` applies it, which drops the session on the old address.

Afterward, from the Mac, ping to `192.0.2.10` gets no reply. Ping to `192.0.2.20` succeeds, and SSH to `user@192.0.2.20` prints:

```text
OK
bc250
inet 192.0.2.20/24 brd 192.0.2.255 scope global noprefixroute enp4s0
default via 192.0.2.1 dev enp4s0 proto static metric 100
```

NetworkManager reports `manual`, `192.0.2.20/24`, gateway `192.0.2.1`, DNS `192.0.2.1`. The gateway answers a ping, and `getent hosts github.com` resolves.

Phase 2 is complete.

---

## 9. Phase 3 — CPU mask

Root status of the core-enable register:

```text
SMN 0x0115A870 = 0x7D  enabled=[0 2 3 4 5 6] disabled=[1 7]
state: UNKNOWN mask
cores visible to this kernel: 6
```

The usual factory mask is `0x77` (cores 3 and 7 off). This board is `0x7D` (cores 1 and 7 off). `bc250-8core-unlock.sh apply` refuses any mask other than `0x77`, and the SMU write it uses can only store `0xFF`. The CPU stays at 6 cores / 12 threads. `stress-ng` 0.22.02-1.1 is installed for a later core test if that decision changes.

---

## 10. Phase 4 — 40 CU unlock

The harvest map, read before the unlock, was the clean factory pattern: the first 6 CUs of each block, 24 of 40 active.

`bc250-toolkit.sh` on GitHub no longer patches `amdgpu`. Its 40-CU script writes the registers with `umr` after the driver has already counted the CUs, so `num_cu` stays 24. The unlock that changes the count is `duggasco/bc250-40cu-unlock`, which inserts the register writes into `gfx_v10_0_get_cu_info()`. That script is written for a Debian GCC kernel. Three edits were required before it would build `7.3.8-1-cachyos`:

- The patch anchor `static.*gfx_v10_0_get_cu_info` matches a forward declaration in this kernel. The next `mutex_lock` is in a different function. The script now anchors on `amdgpu_gfx_parse_disable_cu`, which appears once, immediately before the lock inside the real CU function.
- The script accepted the patch only if the file contained `bc250-cc-clear`. The inserted block says `bc250-40cu-enable`, so a correct edit was thrown away. The check now looks for `bc250-40cu-enable`.
- This kernel was built with Clang 23 (`-mllvm`, LTO). `make` was invoking GCC. The build line is now `make LLVM=1`. The headers package also omits `amdgpu_trace.h`, so before `make` the script copies `amdgpu/*.h` into `/lib/modules/7.3.8-1-cachyos/build/drivers/gpu/drm/amd/amdgpu/`.

The AMDGPU sources came from `cachyos-7.3.8-1.tar.gz` (CachyOS Linux 7.3.8 tag), extracted so `gfx_v10_0.c` sits at `/usr/src/linux-source-7.3.8/drivers/gpu/drm/amd/amdgpu/gfx_v10_0.c`. That is the path `find_source` already searches. The commands that finished the install:

```bash
sudo cp -a "$HOME/linux-source-7.3.8" /usr/src/linux-source-7.3.8
cd "$HOME/bc250-40cu-unlock"
sudo ./scripts/bc250-enable-40cu.sh build
sudo strip --strip-debug /usr/src/linux-source-7.3.8/drivers/gpu/drm/amd/amdgpu/amdgpu.ko
sudo zstd -f /usr/src/linux-source-7.3.8/drivers/gpu/drm/amd/amdgpu/amdgpu.ko \
  -o /lib/modules/7.3.8-1-cachyos/kernel/drivers/gpu/drm/amd/amdgpu/amdgpu.ko.zst
sudo depmod -a 7.3.8-1-cachyos
echo 'options amdgpu bc250_cc_write_mode=3' | sudo tee /etc/modprobe.d/bc250-40cu.conf
sudo systemctl disable --now bc250-unlock.service
sudo reboot
```

The unstripped module was 698 MB. After `strip --strip-debug` it was 37 MB and compressed to 6.8 MB. The stock module was copied to `amdgpu.ko.zst.bc250-backup` in the same directory before the replacement. The `umr` service `bc250-unlock.service` was disabled so it would not write the registers again after the driver had counted the CUs.

It applies on every boot of this kernel because both pieces stay on disk: the patched `amdgpu.ko.zst` is the module the kernel loads, and `bc250_cc_write_mode=3` in `/etc/modprobe.d/bc250-40cu.conf` turns the patch on. `linux-cachyos-lts` was not modified. A later `linux-cachyos` package update that replaces `amdgpu.ko.zst` removes the patch until this build is repeated for the new kernel.

After reboot:

```text
bc250_cc_write_mode = 3
num_cu = 40
num_cu_per_sh = 10
active_cu_number 40
se=0 sh=0 CC=0xfff80000->0xffe00000 SPI=0x00000007->0x0000001f
se=0 sh=1 CC=0xfff80000->0xffe00000 SPI=0x00000007->0x0000001f
se=1 sh=0 CC=0xfff80000->0xffe00000 SPI=0x00000007->0x0000001f
se=1 sh=1 CC=0xfff80000->0xffe00000 SPI=0x00000007->0x0000001f
```

Compute verification through RADV, 16,777,216 elements per pass, 128 iterations, 30 passes:

```text
device=AMD BC-250 (RADV GFX1013)
summary elements=16777216 passes=30 total_checked=1006632960 errors=0 int_errors=0 fp_errors=0
```

FurMark, a GPU-bound `vkmark` comparison, and per-WGP reboot isolation were not run. The CPU remains at 6 cores.

---

## 11. Phase 5 — llama.cpp on Vulkan

`/sys/module/ttm/parameters/pages_limit` was 1945852 (~7.4 GiB) before this step. After the modprobe file, `mkinitcpio -P`, and a reboot it reads 4194304. The running kernel is still `7.3.8-1-cachyos`, and `dmesg` still reports `active_cu_number 40`.

```bash
echo "options ttm pages_limit=4194304 page_pool_size=4194304" | sudo tee /etc/modprobe.d/ttm-gpu-memory.conf
sudo mkinitcpio -P
```

The 16 GiB swapfile was created with copy-on-write turned off before the data was written. On btrfs, `chattr +C` after `dd` does not apply to extents that already exist.

```bash
sudo rm -f /swapfile
sudo touch /swapfile
sudo chattr +C /swapfile
sudo dd if=/dev/zero of=/swapfile bs=1M count=16384 status=progress
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon -p 10 /swapfile
echo '/swapfile none swap sw,pri=10 0 0' | sudo tee -a /etc/fstab
```

zram is 2 GiB at priority 5, so the NVMe swapfile (priority 10) is used first:

```text
/etc/systemd/zram-generator.conf.d/small.conf
[zram0]
zram-size = 2048
swap-priority = 5
```

This kernel has no `/sys/devices/system/cpu/cpu0/cpufreq` directory, so the guide's performance-governor tmpfiles line has nothing to write.

llama.cpp was built from a shallow clone of `ggml-org/llama.cpp`. CMake also needed `spirv-headers`, which the guide's package list does not include. The first configure failed without it. The server process holds `/dev/dri/renderD128` open.

```bash
sudo pacman -S --needed --noconfirm base-devel git cmake ninja vulkan-headers shaderc glslang vulkan-icd-loader spirv-headers
git clone --depth 1 https://github.com/ggml-org/llama.cpp
cmake -S "$HOME/llama.cpp" -B "$HOME/llama.cpp/build" -DGGML_VULKAN=ON -DCMAKE_BUILD_TYPE=Release
cmake --build "$HOME/llama.cpp/build" -j"$(nproc)"
```

The four GGUFs came from Unsloth and landed in `$HOME/models/`:

```bash
curl -fL -o Qwen3.5-9B-Q5_K_M.gguf \
  https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/main/Qwen3.5-9B-Q5_K_M.gguf
curl -fL -o Qwen3.5-9B-Q8_0.gguf \
  https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/main/Qwen3.5-9B-Q8_0.gguf
curl -fL -o gemma-4-12b-it-Q5_K_M.gguf \
  https://huggingface.co/unsloth/gemma-4-12b-it-GGUF/resolve/main/gemma-4-12b-it-Q5_K_M.gguf
curl -fL -o gemma-4-12b-it-Q6_K.gguf \
  https://huggingface.co/unsloth/gemma-4-12b-it-GGUF/resolve/main/gemma-4-12b-it-Q6_K.gguf
```

`llama-server` runs in router mode from `/etc/systemd/system/llama-server.service` (enabled). Only one model is loaded at a time (`--models-max 1`). The preset `$HOME/models/models.ini` gives every model `-ngl 999`, flash attention, jinja, and q8_0 KV. Qwen stores a growing cache on 8 of 32 layers. Gemma stores a growing cache on 8 of 48 layers, and the other 40 are a fixed 1,024-token window.

```bash
sudo ufw allow from 192.0.2.0/24 to any port 8080 proto tcp
sudo ufw allow from 100.64.0.0/10 to any port 8080 proto tcp
sudo systemctl daemon-reload
sudo systemctl enable --now llama-server.service
```

| Model | File | Context the server allocates |
|---|---|---|
| Qwen3.5-9B Q5_K_M | 6.2 GB | 262144 |
| Qwen3.5-9B Q8_0 | 8.9 GB | 131072 |
| gemma-4-12b-it Q5_K_M | 7.9 GB | 131072 |
| gemma-4-12b-it Q6_K | 9.2 GB | 32768 |

The machine reports 14.8 GiB of RAM. Weights plus the q8 cache at the windows above are about 10.4 GiB, 11.0 GiB, 9.1 GiB, and 9.5 GiB. Qwen Q8 at 256k would be about 13.1 GiB and does not fit. Each of the four answered a short completion from the Mac.

A Zed agent prompt of 28,802 tokens on Gemma Q6 used almost the whole 32,768 window: the 400-token reply fit, and the next tool turn crossed the limit. The other three windows still had about 100k tokens or more left after a prompt of that size. Gemma Q6 can move to 64k (about 9.8 GiB) or 128k (about 10.3 GiB). That change has not been applied.

Nothing loads at boot. `load-on-startup` was removed from the Qwen preset, and the service runs with `--sleep-idle-seconds 300`, so a model is unloaded after five minutes without a request. Unloading it dropped RAM use from about 11 GiB to under 1 GiB. The GPU power sensor stayed at about 56 W.

Zed on the Mac reads `~/.config/zed/settings.json`. The `llama.cpp` provider points at the Tailscale address of the board on port 8080. The LAN address is also routed into the Tailscale tunnel on this Mac, and that path returns "no route to host", which leaves the model picker empty. The agent default is still the existing `eos` / `glm-5.3` provider.

---

## 12. ACPI idle states and CPU frequency steps

The modded P3.00 BIOS had not injected its own CPU power-management tables. The only CPU SSDT was the stock `AMD CPU` idle table. It referenced `\_PR.C000` through `\_PR.C00B` and failed to resolve all 12 of them. There was no cpuidle directory and no cpufreq directory. A second SSDT, `AmdTable`, is unrelated. That is the broken stock setup `e-tho/bc250-acpi-fix` replaces, so the 6-core tables do not stack on top of an existing fix.

The tables were built from that repo with `acpica` and installed through the mkinitcpio hook. `mkinitcpio -P` does not update Limine, so `limine-update` was required before the reboot.

```bash
sudo pacman -S --needed --noconfirm acpica
git clone --depth 1 https://github.com/e-tho/bc250-acpi-fix "$HOME/bc250-acpi-fix"
make -C "$HOME/bc250-acpi-fix"
sudo mkdir -p /etc/initcpio/acpi_override
sudo cp "$HOME/bc250-acpi-fix"/SSDT-*.aml /etc/initcpio/acpi_override/
sudo sed -i '/^HOOKS=/ { /acpi_override/q; s/microcode/& acpi_override/; q }' /etc/mkinitcpio.conf
sudo limine-update
sudo reboot
```

After reboot the kernel is still `7.3.8-1-cachyos` and `active_cu_number` is still 40. dmesg shows `Table Upgrade: override [SSDT- AMD- AMD CPU]` plus the new `PSTATES` and `STUBS` tables. The 12 unresolved-symbol errors are gone.

```text
idle states: POLL C1 C2
C2 address: 0x414
frequency steps: 3.20 GHz, 2.55 GHz, 2.33 GHz, 1.96 GHz, 1.82 GHz, 1.60 GHz, 1.27 GHz, 800 MHz
driver: acpi-cpufreq
governor: performance
```

The performance governor is the Phase 5 tmpfiles line. It had nothing to write until this reboot created the cpufreq files, so it took effect. The GPU power sensor was still about 56 W. That line was later changed to `schedutil`. With `schedutil`, the cores idle near 800 MHz and SSH stays up. The GPU sensor stayed at about 56 W, because it measures the GPU and the GPU was still pinned at 1500 MHz.

---

## 13. GPU governor

`amdgpu` on this APU does not scale the clock. `power_dpm_force_performance_level` rejects `low` and `manual`, and `pp_dpm_sclk` stays on 1500 MHz. `cyan-skillfish-governor-smu` 0.4.15 sets the clock through the SMU. It was installed from the AUR. The shipped voltage curve was left as packaged. The frequency ceiling in `/etc/cyan-skillfish-governor-smu/config.toml` was set to 1500 MHz, which is the stock operating point in the build guide. The floor stays at 1000 MHz.

```bash
paru -S --needed cyan-skillfish-governor-smu
sudo sed -i 's/^max = 1850/max = 1500/' /etc/cyan-skillfish-governor-smu/config.toml
sudo systemctl enable --now cyan-skillfish-governor-smu
```

The service verified SMU communication and reported an initial range of 1000–1500 MHz. At idle the active step moved to 1000 MHz and the GPU power sensor fell from about 56 W to about 40 W.
