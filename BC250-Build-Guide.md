# ASRock BC-250 — Build & Unlock Guide

**Goal:** one box for gaming + headless local AI · CachyOS (Limine) · llama.cpp on Vulkan · stock clocks, fully unlocked hardware (8c/16t CPU + 40 CU GPU)

**Board:** ASRock BC-250 — AMD Cyan Skillfish APU (Zen 2, 6c/12t stock · GFX1013 "RDNA 1.5", 24 CU stock · 16 GB GDDR6 unified memory, 256-bit bus)

*Written November 2026. Community sources: elektricM docs, katzzero community guide, akandr/bc250 AI-stack guide, tfabris/BC-250, and the repos linked at the end.*

---

## Contents

- [1. Parts inventory](#1-parts-inventory)
- [2. Print plan — read before printing MK-ULTRA Uno](#2-print-plan--read-before-printing-mk-ultra-uno)
- [3. Order of operations (answers "do I need an OS first?")](#3-order-of-operations)
- [Phase 0 — Bench bring-up, stock](#phase-0--bench-bring-up-stock)
- [Phase 1 — BIOS flash (no OS required)](#phase-1--bios-flash-no-os-required)
- [Phase 2 — CachyOS install with Limine](#phase-2--cachyos-install-with-limine)
- [Phase 3 — 8-core CPU unlock](#phase-3--8-core-cpu-unlock)
- [Phase 4 — 40-CU GPU unlock + validation without games](#phase-4--40-cu-gpu-unlock--validation-without-games)
- [Phase 5 — AI stack (llama.cpp on Vulkan)](#phase-5--ai-stack-llamacpp-on-vulkan)
- [Monitoring — BC250 Telemetry](#monitoring--bc250-telemetry)
- [Quick reference — limits, verification, rollback](#quick-reference--limits-verification-rollback)
- [Key references](#key-references)

---

## 1. Parts inventory

### In hand

| Part | Details | Notes |
|---|---|---|
| **ASRock BC-250 board** | Cyan Skillfish APU, 16 GB GDDR6 (soldered), stock BIOS P3.00 (per seller) | 220 W nameplate. Two SPI flash chips: **BIOS_A1** (16 MB — the one you flash) and **SIO1_R** (512 KB SuperIO — never touch) |
| **PSU: FSP FSP750-75AGPAA** | Genuine 750 W-class dual-rail flex-ATX. Label: +12V1 56 A / +12V2 30 A / −12 V 0.2 A, AC 100–240 V @ 10 A, 2× 6+2 PCIe. 165 × 80 × 40 mm | The odd P/N on the label (9PA1805200) is gray-market label sloppiness, independently decoded as FSP 750 W-class (FSP P/N scheme: 9PA + wattage). Proven in a past Ryzen 3600 + Vega 64 rig at ~400–430 W sustained — ample for this board (~230 W worst case stock, ~300 W unlocked-pushed) |
| **P14 → 24-pin ATX adapter** | mosfetparty/bc250-psu-adapter style | Plugs the BC-250's 14-pin control connector (P14) into a standard ATX 24-pin so a normal PSU can run the board |
| **ATX PS_ON jumper** | Shorts PS_ON (pin 16) to ground (pin 15) on the 24-pin | PSU is permanently on; the board's own power circuit does the switching |
| **Arctic P12 Pro PST 120 mm fan** | PWM PST, daisy-chainable | Mounts to the stock heatsink over the APU (after fin-bending) |
| **NVMe SSD** | PCIe Gen 3-era drive | Correct choice — the BC-250's M.2 slot is older-generation; a Gen 4/5 drive is wasted money |
| **USB stick** | FAT32, ≥ 8 GB | BIOS flash + OS install |
| **DisplayPort → HDMI adapter / DP cable + USB keyboard** | — | Needed for BIOS, flash, and installer (the flash cannot be done headless) |

### Power architecture (as planned)

```
FSP750-75AGPAA
 ├─ 24-pin ──► P14→24pin adapter ──► BC-250 P14        (adapter jumpers PS_ON: PSU always on)
 ├─ 6+2 PCIe #1 ──► J1000 (board 8-pin 12 V)           (this powers the board today)
 └─ 6+2 PCIe #2 ──► Micro-Fit harness ──► J2000/J2001   (supplemental 12 V — add for 40-CU daily use)

Board jumper: AUTO_PWRON1 pins 1–2 = auto power-on when 12 V present (no power button needed)
```

- **Why the supplemental feed:** the single 8-pin at J1000 is community-documented to melt under sustained loads past ~250 W. Stock and 40-CU-at-sane-clocks (~125 W GPU) is fine on J1000 alone; the Micro-Fit feed is cheap insurance for daily 40-CU use.

**J2000/J2001 supplemental feed — what it is, how to feed it** (researched Nov 2026; ready-made adapters now exist):

- Both are 8-pin (2×4) **Micro-Fit 3.0 BMI** headers (ALLTOP-made, interchangeable with Molex 444280801). Each carries 3× 12 V + 3× GND at 5 A/contact → **360 W across both; always use both, not one**. Status pins: J2000 = LED1/LED2 (active-low outputs mirroring the mining rack's backplane LEDs), J2001 = PGD (PGOOD — **shorting it to ground powers the board off**). Community pinout tables disagree on PGD's exact position (top vs bottom right of J2001), so adapters wire only the 12 V/GND pairs and leave status pins unconnected — for DIY, follow the ajz811 KiCad files rather than a pinout table.
- **Adapter options** (was a DIY-only job when this plan was first written):

| Option | Source | Notes |
|---|---|---|
| EPS 8-pin → 2× Micro-Fit PCB | mosfet.party — "eps-8pin to dual microfit adapter", $25 | Same seller as the PS_ON adapters. Sells in restock batches (Discord for timing). Input is a CPU/EPS cable — **never force a PCIe 8-pin in**; PCIe and EPS pinouts are mirrored (12 V where GND should be = dead board) |
| EPS12V → 2× Micro-Fit cable | MODDIY 6837 (standard) / 6818 (Supermicro pinout) | Cable-style rather than PCB |
| PCIe 8-pin → Micro-Fit cable | eBay 318583862697 ("BC250 Power Cables, PCIe 8 Pin To Microfit", 18 AWG) | Direct fit for a spare 6+2 when the PSU has no spare EPS output |
| DIY PCB (open KiCad) | github.com/ajz811/BC250-Power-Adapter | ~$16–28 in parts: 2× Molex **0447690801** (DigiKey, $4.75 ea — the receptacle that plugs onto J2000/J2001) + PCIe/EPS male headers; "no components, just copper". Has both a PCIe and an EPS input header, so it can take the spare 6+2 directly |

- **Cautions:** ① feed J1000 and J2000/J2001 from the **same 12 V rail** — the FSP750 is dual-rail, and paralleling two independent rails through the board can trip OCP (if both 6+2 PCIe leads share 12V2, the planned PCIe #1 + #2 wiring is already correct — verify against the PSU's rail assignment). ② 16 AWG for any DIY wiring — 18 AWG has melted on this board under sustained load. ③ The Micro-Fit feed **supplements** J1000, never replaces it (mosfet.party's thermal image of the board powered only through the adapter is test config, not a usage recommendation).
- AUTO_PWRON1 pins 2–3 is the alternative "wait for power button" mode (the two back-panel buttons still work either way).

### Still to print / obtain

| Item | Source | Notes |
|---|---|---|
| **BC-250 Minimal Case** (initial testing) | makerworld.com/en/models/2265796 (profileId 2469300) | Most minimal/open, least restrictive — ideal for bench + early unlock testing |
| **Final case — see section 2 first** | MK-ULTRA Uno / MKUU+ — links in section 2 | ⚠️ Profile choice matters — the FSP750-75AGPAA is wider than the "Apevia spec" reference |
| **Fin-bending "Scooper" tool** | printables.com/model/1282906-bc-250-scooper | Print this before mounting the fan — bending the closed heatsink fins open over the APU is the single biggest cooling win |
| Phanteks T30-120 (later upgrade) | — | Swap in if you push clocks/thermals later; P12 Pro is fine at stock |
| **J2000/J2001 supplemental feed** (optional for stock, add for 40-CU daily) | See "J2000/J2001 supplemental feed" above — mosfet.party $25 / MODDIY / eBay / ajz811 DIY PCB | Micro-Fit 3.0 pair; use both connectors, same 12 V rail as J1000, 16 AWG |

---

## 2. Print plan — read before printing MK-ULTRA Uno

The MK-ULTRA Uno **"Apevia spec"** profile looks close to a flex-ATX PSU, but the channel width is the limit. **Check this before you print:**

| Profile reference | PSU dimensions it's cut for |
|---|---|
| Apevia ITX-PFC500W (the "Apevia spec") | **160 × 73.66 × 41.2 mm** |
| FSP500-30AS (FSP flex profile) | **170 × 81.5 × 40.5 mm** |
| **This build's PSU (FSP750-75AGPAA)** | **165 × 80 × 40 mm** |

The Apevia profile's 73.66 mm PSU channel is **6+ mm too narrow** for the 80 mm-wide FSP — it will not fit, period. The dimensional match for that PSU is the **FSP500-30AS profile** (slightly oversized in length, right on width) or the **universal screw-mount remix**.

Recommended print set:

1. **MKUU+** (dderps' remix of the Uno) — MakerWorld 3021754 / Printables 1835961. Ships FSP / Apevia / Metalfish PSU profiles, explicit 25 mm and 30 mm fan shroud plates, no heatsink modifications required. **Use its FSP500-30AS profile**, not Apevia.
2. Or the **universal screw-mount remix** (jinson, MakerWorld 3199391) if you want adjustable PSU mounts.
3. Either way, open the 3MF in the slicer first and measure the PSU bay channel against 165 × 80 × 40 mm before committing ~20 h of PETG.
4. Material: PETG, ~600 g, ~20 h. Avoid enclosing the back of the board — the GDDR6 chips live under the rear plate and need airflow (community reports one RAM chip running ~10 °C above the others even at idle).

(The CPRS case on Printables 1581871 was ruled out earlier — its 185 × 73.5 mm bay is also too narrow.)

---

## 3. Order of operations

```
Phase 1  BIOS flash (EFI shell from USB — NO operating system needed)
   └─► CMOS clear (critical, or settings won't save)
        └─► BIOS settings (iGPU / UMA / IOMMU / UEFI)
             └─► Phase 2  CachyOS install (Limine)
                  └─► Phase 3  8-core unlock (software, reversible)
                       └─► Phase 4  40-CU unlock (software, reversible)
                            └─► Phase 5  AI stack + headless hardening
```

**You do not need to install CachyOS before the flash.** The flash runs from the UEFI shell (AfuEfix64.efi on a FAT32 USB stick) with all drives unplugged — no OS involved. The software unlocks (Phases 3–4) are the only steps that need Linux installed.

Your board is on stock P3.00 and the target is modded P3.00 (BC250_3.00_CHIPSETMENU.ROM — same version with the chipset menu exposed). That's a routine same-version reflash; the `Robin5.00` rename is only the filename `Flash.nsh` expects, not a version statement. Do **not** chase P4.00 (unstable) or P5.00 (brick-prone, breaks EFI-script unlocks) — modded P3.00 is the community-recommended stable target.

---

## Phase 0 — Bench bring-up (stock)

**Do this before touching the BIOS.**

1. **Inspect the board.** Note the two SPI chips near the edge: `BIOS_A1` (16 MB, Winbond W25Q128JVSQ — flash target) and `SIO1_R` (512 KB — never flash). Check the CR2032 battery is present.
2. **Bench safely.** Non-conductive surface (the printed Minimal Case is perfect). No SSD needed yet.
3. **Wire power:**
   - 24-pin → P14 adapter → board
   - 6+2 PCIe #1 → **J1000** (the 8-pin 12 V receptacle). Use all 8 pins — no 6→8 adapters.
   - PS_ON jumper in place (PSU always on)
   - **AUTO_PWRON1 → pins 1–2** (auto power-on)
4. **Connect DP→HDMI adapter + keyboard.**
5. **First boot:** spam **Del** to enter BIOS. Confirm version reads **P3.00**. Don't bother configuring anything — the post-flash CMOS clear will wipe it.
7. Optional but wise: if you own (or will order) a **CH347** programmer, dump a backup of the stock BIOS now via the J4004 header. It's your un-brick safety net for every later step.

---

## Phase 1 — BIOS flash (no OS required)

**Files:**

- `BC250_3.00_CHIPSETMENU.ROM` — modded P3.00 by Segfault, from https://gitlab.com/TuxThePenguin0/bc250-bios/ (GitHub mirror: https://github.com/MrrZed0/bc-250-bios)
- `4U12G BIOS Update.zip` — flasher package (AfuEfix64.efi, Flash.nsh, utilities) — https://github.com/kenavru/BC-250/raw/refs/heads/main/4U12G%20BIOS%20Update.zip

**Back up your stock BIOS first — `Flash.nsh` does NOT do it for you.** The script is literally two lines — `AfuEfix64.efi <ROM> /p /b /n /k /x /rlc:e`, then `reset` — a pure write with no dump. Make the backup in the same EFI shell session, right before running `Flash.nsh`:

```
blk0:
AfuEfix64.efi STOCK-P300-BACKUP.ROM /O     # /O = save current ROM image to file (standard AMI AFU command)
AfuEfix64.efi STOCK-P300-BACKUP.ROM /D     # optional: verification pass on the dump, no flashing
```

Keep the backup on the USB stick and copy it off the board afterward. Then hash it and compare (elektricM's verified-sources table):

| File | SHA256 |
|---|---|
| Stock P3.00 (`BC250_3.00.ROM`) — your backup should match this | `07595ca3aecf8a4caa28a397b5298f3946a1b769f87b16f67adc369c3f69045c` |
| Modded P3.00 (`BC250_3.00_CHIPSETMENU.ROM`) — verify your **download** against this before flashing | `48fbe5d366e6a56e2fdffdca848426216ba1f083610dab63db89d2f4e6c940b5` |

A match on the first = your board is on the standard stock P3.00 (confirms the seller's claim). A mismatch = your board runs some other revision (P4.00 exists in the wild) — identify it before flashing anything.

**Alternative backup routes:**

- **flashrom from the CachyOS live USB** (boot it a day early, before the flash): `sudo pacman -Sy flashrom`, then `sudo flashrom -p internal -r backup-stock.rom` **twice** and `cmp` the two dumps — two byte-identical reads prove the dump is trustworthy (elektricM Method 3, verified end-to-end on a real board). Bonus safety property: `-p internal` can only reach the 16 MB BIOS chip — it physically cannot touch the SuperIO's 512 KB chip.
- **CH347 dump via the J4004 header** — belt-and-braces; works with no OS and even on a dead board, and it's the same tool that un-bricks you later.
- The **Forbidden-Darkness UEFI menu script** backs up automatically before flashing — but it flashes the *MeiMeiDXE* variant (permanent 8-core unlock in firmware + boot-block write = highest-risk flash), not the plain chipset-menu BIOS this build uses. Not a match for your plan.

**Last-resort net:** even with no personal backup, stock P3.00 is publicly re-downloadable from the same GitLab repo — reverting is always possible. Your own dump still matters because it captures *your* board's exact revision and NVRAM/EFI variables. Also note: the `4U12G` zip ships its own `Robin5.00`, which is **stock P5.00** (hash `0d6f136cb120cf3b2de26d5c4d7f255604fdbf4b9442af5ba55419b95b89aa82`) — move it off the stick before renaming your modded ROM over it; it's a handy extra fallback image.

**Prepare the USB:**

1. Format the stick **FAT32**.
2. Extract the zip; copy the `BIOS EFI` folder contents to the USB root. The root must contain: `AfuEfix64.efi`, `Flash.nsh`, `amdvbflash.efi`, `EFI/`.
3. Rename `BC250_3.00_CHIPSETMENU.ROM` → **`Robin5.00`** (capital R, no extension). (Alternative: edit `Flash.nsh` to point at the original filename.)
4. **Unplug the SSD and any other drives** — this forces the board into the EFI shell.

**Flash:**

5. Insert USB, power on. If it doesn't land in the shell automatically, spam Del and pick the USB as boot device.
6. At the yellow `Shell>` prompt type `blk0:` (space after the colon), Enter.
7. Type `Flash.nsh`, Enter. (Non-US keyboard layouts have produced typos here — if it fails, wait a few minutes and retype.)
8. **Wait.** Do not interrupt power. If it appears hung, give it at least 15 minutes before even considering anything.
9. It reboots itself — power off immediately, remove the USB stick.

**CMOS clear — do not skip (settings will not persist otherwise):**

- **Option A (recommended):** unplug PSU, pull the CR2032 for ≥ 60 s, press the power button 5× to drain caps, reinsert, boot.
- **Option B:** move jumper `CLRCMOS1` to pins 2–3 for 20 s, back to 1–2, boot.
- Verify the clear took (system clock wrong). If settings still won't stick, repeat with the NVMe SSD removed.

**Configure BIOS (spam Del):**

```
Chipset → GFX Configuration:
  Integrated Graphics Controller = Forces
  UMA Mode                       = UMA_SPECIFIED
  UMA Frame Buffer Size          = 512M        ← dynamic; Linux grows VRAM as needed

Advanced → CPU Configuration:
  IOMMU = Disabled                              ← broken on BC-250, must be off

Boot:
  Boot Mode = UEFI

F10 → save & exit
```

512M dynamic is the right choice for a mixed gaming + AI box: Linux allocates up to ~14 GB for the GPU on demand while keeping most of the 16 GB as system RAM when idle. (Fixed 4G/6G splits only help pure-gaming edge cases.)

**Recovery, if it ever goes wrong:** CH347T programmer on header J4004, chip BIOS_A1, `flashrom -p ch347_spi -w BC250_3.00_CHIPSETMENU.ROM` (backup before write: `-r backup.bin`). Avoid CH341A programmers — many output 5 V logic that can kill the 3.3 V chip.

---

## Phase 2 — CachyOS install with Limine

### Get the ISO

- Download from **https://cachyos.org/download** — grab the **KDE** ISO (you'll run headless for AI, but KDE is there when the box is a gaming machine; you can drop to text console later).
- Limine has been the installer's **default bootloader since March 2025** — nothing special to select, just don't switch it away from Limine in the installer.

### Write the USB (from your Mac)

```bash
diskutil list                              # identify the USB stick, e.g. /dev/disk4
diskutil unmountDisk /dev/disk4
sudo dd if=CachyOS-KDE-Live-unstable-vX.Y.iso of=/dev/rdisk4 bs=4m
# rdiskN is much faster than diskN on macOS; eject when done
```

### Install

1. **Install the NVMe SSD** (if not already in), boot the USB (spam Del → boot menu → USB).
2. Live session → launch the installer.
3. **Online install** if the board's Ethernet is reachable — pulls the latest packages and kernel.
4. Drive: erase, **btrfs or ext4** — your call; nothing here is BC-250-specific. (If btrfs, remember `chattr +C` on the swapfile in Phase 5.)
5. Kernel selection: **`linux-cachyos`** (default, BORE + sched-ext) **plus `linux-cachyos-lts`** as a fallback boot entry. Having LTS installed is your escape hatch if a future kernel update misbehaves with amdgpu.
6. Bootloader: **Limine** (default).
7. Complete user/partition prompts, install, reboot.

**Kernel version warnings (BC-250-specific amdgpu regressions):** avoid `6.15.0–6.15.6` and `6.17.8–6.17.10`. 6.18.x is a known-good window (the reference AI-stack deployment ran 6.18.9). If an update lands in a bad window, boot the LTS entry and hold the package back.

### Kernel parameters (the Limine way)

CachyOS + Limine does **not** reliably use `/etc/kernel/cmdline` for kernel args. The correct mechanism:

```bash
sudo nano /etc/default/limine
```

Edit/add:

```
KERNEL_CMDLINE[default]="quiet splash"
```

(append any parameters you need there — e.g. later `amdgpu.disable_cu=...` for masking a bad WGP), then:

```bash
sudo limine-update
grep cmdline /boot/limine.conf     # VERIFY the entry actually got the new cmdline
```

Gotcha: once `KERNEL_CMDLINE` is set in `/etc/default/limine`, edits to `/etc/kernel/cmdline` are silently ignored. Always verify via `grep cmdline /boot/limine.conf`.

### First-boot chores

```bash
sudo systemctl enable --now sshd      # SSH from day one — everything below can be done remotely
sudo pacman -Syu                      # full update
```

From your Mac: `ssh-keygen -t ed25519` (once) + `ssh-copy-id user@bc250` for passwordless login.

---

## Phase 3 — 8-core CPU unlock

**Method: GabriWar/bc250-core-cu-unlock** — SMU mailbox tool, no BIOS flash, warm-reboot-persistent, cold-boot-reverts (a guaranteed escape hatch), ships a systemd unit, a core health tester, and the ACPI fix installer. This is the low-risk recommended all-rounder.

**Mechanism (so the behavior makes sense):** it writes the core-enable bitmask at SMN `0x0115A870` (factory `0x77` = 6 cores, `0xFF` = 8 cores) via SMU mailbox message 0x98. A warm reboot preserves it; `poweroff`/PSU switch reverts to `0x77`.

```bash
sudo pacman -S stress-ng git
git clone https://github.com/GabriWar/bc250-core-cu-unlock
cd bc250-core-cu-unlock

sudo ./bc250-8core-unlock.sh status    # expect: 0x77 (6 cores)
sudo ./bc250-8core-unlock.sh apply     # write 0xFF
sudo reboot                            # WARM reboot — preserves the unlock
nproc                                  # → 16

./test-cores.sh                        # per-core stress-ng --verify, 20 s/core (~3 min)
./test-cores.sh 60                     # longer, more thorough sweep

sudo ./bc250-8core-unlock.sh install   # systemd unit re-applies after cold boots
```

**Stop conditions:**

- If `status` shows anything other than `0x77` (e.g. `0xB7`, `0x7B`, `0x7D`) — **stop**. Non-standard factory masks usually mean the factory mapped out defective cores; forcing past it produced glitches and crashes on the one documented board. The board in `Progress.md` reported `0x7D` (cores 1 and 7 off), so the 8-core unlock was not applied and the CPU stayed at 6 cores / 12 threads.
- `test-cores.sh`: `failed > 0` on any core = that core computes **wrong results** — don't use it. One core far below median = marginal, re-test. Spread within ~1% = healthy binning.

**Mandatory companion fixes:**

1. **ACPI fix** — the 6-core ACPI tables only declare 12 threads, so CPUs 12–15 get zero C-states after the unlock (they can't idle and burn power 24/7). The repo bundles it:

   ```bash
   sudo ./bc250-acpi-fix.sh status
   sudo ./bc250-acpi-fix.sh install    # fetches 8-core SSDTs, backs up tables, rebuilds initramfs
   sudo reboot
   cpupower idle-info                  # verify CPUs 12–15 now list C-states
   ```

   (Equivalent upstream: e-tho/bc250-acpi-fix — the unified repo that also adds C1/C2, 800 MHz–3.2 GHz frequency steps, and works on both 6- and 8-core configs.)

2. **GPU metrics fix** — after 8-core unlock the SMU metrics table shifts and GPU clock reporting breaks (`pp_dpm_sclk` shows garbage). Fix in the cyan-skillfish-governor config with `fix-freq = true` (bind-mount fix, no kernel patch). Verify with:

   ```bash
   cat /sys/class/drm/card*/device/pp_dpm_sclk   # sane clock values again
   ```

**Expect:** +10–12 °C under load and higher power draw (two more cores on a shared CPU/GPU budget). At stock clocks you don't need to re-tune anything — but if you ever overclock, note **CPU Vid ≤ 1.325 V is the brick limit**, and a curve stable at 6 cores can be marginal at 8.

**Quick sanity benchmark:** the author's board went 53,610 → 68,039 MIPS in 7-zip (+26.9%). Roughly 80% of boards unlock cleanly (small-sample community figure).

---

## Phase 4 — 40-CU GPU unlock + validation without games

The die physically has 40 CUs; firmware policy ships 24. The unlock patches the amdgpu module (or pokes registers live) to enable WGP 3 and 4 on every shader array. Non-permanent — remove the config, next boot is back to 24.

### 4.1 Read your harvest map first

```bash
git clone https://github.com/duggasco/bc250-40cu-unlock.git
cd bc250-40cu-unlock
./scripts/cu_map.sh
```

```
SE0 SH0: ■■■■■■□□□□        ← clean: first 6 CUs of each block active
SE0 SH1: ■■■■■■□□□□
SE1 SH0: ■■■■■■□□□□
SE1 SH1: ■■■■■■□□□□
24/40 CUs active, 16 harvested
```

A clean block pattern = harvest done for yield segmentation — good odds all 40 are healthy. A **scattered pattern** (`■■□□■■□□■■`) = the factory likely mapped out defective silicon — expect artifacts and plan on masking (see 4.4).

### 4.2 Apply the unlock

**duggasco/bc250-40cu-unlock (CachyOS — the path that changes the CU count):**

This is the unlock that inserts register writes into `gfx_v10_0_get_cu_info()`, so `dmesg` and `vulkaninfo` report 40 CUs. The upstream script targets a Debian GCC kernel. On CachyOS `7.3.8-1-cachyos` the install log in `Progress.md` needed three edits: a unique patch anchor, a post-patch string check for `bc250-40cu-enable`, and `make LLVM=1` plus a copy of the missing `amdgpu/*.h` headers.

```bash
git clone https://github.com/duggasco/bc250-40cu-unlock.git
cd bc250-40cu-unlock
sudo ./scripts/bc250-enable-40cu.sh build
```

**gennro/bc250-toolkit (CachyOS — automated, but read the current script first):**

```bash
curl -sSLO https://raw.githubusercontent.com/gennro/bc250-toolkit/main/bc250-toolkit.sh
# read the script before running it
sudo bash bc250-toolkit.sh
```

The toolkit used to patch the amdgpu module. The GitHub copy later wrote the CU registers with `umr` after the driver had already counted the CUs, so `num_cu` stayed 24. Do not treat a successful toolkit run as proof that the unlock changed the reported CU count.

**WinnieLV/bc250-cu-live-manager (no-reboot TUI, great for testing):**

```bash
git clone https://github.com/WinnieLV/bc250-cu-live-manager.git
cd bc250-cu-live-manager
sudo ./bc250-cu-live-manager.sh
# 'e' — edit WGP table, toggle unlocked WGPs live
# 'f' — full 40-CU dispatch
# 't' — restore factory 24-CU layout
```

### 4.3 Verify

```bash
dmesg | grep active_cu_number                          # → active_cu_number 40
RADV_DEBUG=info vulkaninfo --summary 2>&1 | grep num_cu # → num_cu = 40
```

(Note: debugfs `amdgpu_gca_config` may still read 24 with the live-manager — the driver initialized at 24 and UMR patches registers after. `dmesg` + `vulkaninfo` are the truth.)

**Known-good envelope at stock-ish settings: 1500 MHz / 900 mV** (the community sweet spot — comfortably within the 85 °C throttle and well away from every documented crash mode).

### 4.4 CU health validation — no games required

You have no games right now, and that's fine: FurMark alone is actually *known* to pass boards that fail in games, so a layered synthetic plan is arguably better anyway. Run these in order:

**1. FP32 compute verification (the closest thing to a CU lie detector):**

```bash
cd bc250-40cu-unlock
./scripts/bc250-compute-verify.sh        # ~100M multiply-adds checked for wrong results — no reboot
```

This is the test community members said "would surely have highlighted" the subtle bad-CU cases that FurMark missed.

**2. Per-WGP isolation with the live manager (no reboots):** enable the harvested WGPs **one at a time** (`e` in the TUI), run `bc250-compute-verify.sh` and FurMark after each, watch for artifacts/hangs. A bad WGP announces itself immediately. If you find one, binary-search the set (disable half, test, halve again). Most-thorough-but-slow alternative: `sudo ./scripts/bc250-cu-health-test.sh start` (20 reboots, one per WGP).

**3. FurMark (Linux) — visual artifact + thermal check:**

```bash
# from https://geeks3d.com/furmark/ — Linux 64-bit zip
cd ~ && curl -L -o furmark.7z https://geeks3d.com/dl/get/833
7z x furmark.7z && cd FurMark_linux64
./FurMark_GUI                              # MUST run on the local display — segfaults over SSH
```

Watch the donut for **flashing white/colored pixels, micro-stutter, or lines** — those mean unstable CUs. Expect **95+ FPS** at 40 CU / ~1750–2100 MHz; 75–80 °C = excellent, 84–85 °C = normal throttle point, 90 °C+ = stop. (Occasional anomalous 55–80 FPS runs happen — close/reopen, or reboot and rerun.)

**4. vkmark — sustained Vulkan load + before/after scaling:**

```bash
sudo pacman -S vkmark
vkmark
```

Run once at 24 CU (before the unlock, or after `t` in the live manager) and once at 40 CU. GPU-bound scenes should improve ~1.3–1.6× — a useful cross-check that the extra CUs are actually doing work, not just enumerated.

**5. llama.cpp as a CU exerciser** (you're installing it anyway — Phase 5): prompt-processing is compute-bound, which is exactly what the extra CUs feed (median **+50% prefill** at 40 CU). Two uses:

- `llama-bench -m model.gguf` — pp512 numbers at 24 vs 40 CU (reference board: 230 → 372 tok/s at governor clocks).
- **Greedy-decode sanity test:** run the same factual/arithmetic prompt with `--temp 0` before and after the unlock. Coherent, correct output at 40 CU = the ALUs are computing correctly. Garbage tokens, repeated junk, or hangs = a bad CU is corrupting tensor math — this catches CU faults the donut never will.

**6. BC250 Telemetry during all of it** — watch board power and temps live so you can correlate any instability with a power/thermal event (install in the Monitoring section below).

**Subtle-symptom cheat sheet (from community bad-CU reports):** graphics pipeline freezing while audio keeps playing (seen specifically with ray tracing / HelixSR-class paths), a system hang the instant a specific WGP set is enabled, green-dot artifacts. If any of these appear, mask the WGP (next paragraph) rather than pushing through.

**Masking a bad WGP** (CUs are masked in pairs — `disable_cu` indexes WGP pairs as `SE.SH.WGP-pair`):

```
# /etc/modprobe.d/bc250-40cu.conf — example: drop WGP pair 4 everywhere → 32 CUs
options amdgpu bc250_cc_write_mode=3 disable_cu=0.0.4,0.1.4,1.0.4,1.1.4
```

Then `sudo mkinitcpio -P` and reboot. Generate the mask from test results automatically: `./scripts/bc250-cu-mask.sh --results results.tsv`.

**SE symmetry note:** the GPU is 2 shader engines running symmetrically. With 20 + 18 healthy CUs you get **36 effective**, not 38 — the extras draw power but don't contribute. Don't chase odd counts.

### 4.5 Hard limits (memorize these)

| Symptom | Trigger | Rule |
|---|---|---|
| **OCP hard lock** — monitor standby, power/reset dead, cable pull required | 2400 MHz at any voltage | **Never 2400 MHz.** Stay ≤ 2300 MHz |
| Hard lock — reset fails, power drops to ~20 W | > 1000 mV at 2300+ MHz | Keep voltage ≤ 1000 mV up there |
| Soft freeze — reset works | < 1000 mV instability | +10–15 mV |

You're running stock clocks (1500 MHz / 900 mV sweet spot is the governor default anyway) — all three of these live well above your operating point. The other reason for the J2000/J2001 supplemental feed: sustained 40-CU loads are where the J1000 connector overheating reports come from.

**Measured 40-CU payoff (llama.cpp, 11-model A/B):** median **1.32× generation / 1.50× prefill**, at +15 W and ~+5 °C.

---

## Phase 5 — AI stack (llama.cpp on Vulkan)

GFX1013 has no ROCm userspace and OpenCL/rusticl doesn't work — **Vulkan is the compute path**. Direct llama.cpp beats Ollama substantially on MoE models (59.5 vs 25.1 tok/s on Qwen3.5-35B-A3B — the Ollama expert-dispatch path is the bottleneck), which is why you're going direct. Note the gap is **MoE-specific**: on dense models the two runtimes measure identically (deepseek-r1:14b: 22.1 vs 21.2 tok/s) — direct llama-server never costs you anything, and you keep full control of flags, KV type, and context.

### 5.1 Kernel memory tuning (unlocks 14B-class models)

The GTT/TTM default cap (~7.4 GiB) silently blocks larger models — 14B models load but fail with allocation errors at inference. Fix:

```bash
echo "options ttm pages_limit=4194304 page_pool_size=4194304" | \
  sudo tee /etc/modprobe.d/ttm-gpu-memory.conf
sudo mkinitcpio -P
sudo reboot

# VERIFY — this is the single most-missed step in the whole community guide:
cat /sys/module/ttm/parameters/pages_limit    # MUST read 4194304 (= 16 GiB). 3145728 (= 12 GiB) = broken ✗
```

**Gotchas:**

- **Do NOT add `amdgpu.gttsize`** — it's deprecated on modern kernels; removing it actually *increases* GTT to 16 GiB. (This supersedes the old elektricM `amdgpu.gttsize=14750 ttm.pages_limit=3959290` advice.)
- If the value reads 3145728 despite the modprobe config: check `/etc/tmpfiles.d/` — systemd-tmpfiles runs **after** boot and silently wins over cmdline and modprobe.d. Make sure no tmpfiles entry sets a lower value.
- After tuning, Vulkan reports ~16.5 GiB across two overlapping heaps of the same 16 GB pool. Real model+KV ceiling is ~13 GiB.

### 5.2 Swap + zram + CPU governor

```bash
# 16 GiB NVMe swapfile, high priority (survives inference peaks; steady-state use is only ~400–850 MB)
sudo dd if=/dev/zero of=/swapfile bs=1M count=16384 status=progress
sudo chattr +C /swapfile          # btrfs only — disable CoW
sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon -p 10 /swapfile
echo '/swapfile none swap sw,pri=10 0 0' | sudo tee -a /etc/fstab

# Shrink zram (default competes with model weights for physical RAM)
sudo mkdir -p /etc/systemd/zram-generator.conf.d
printf '[zram0]\nzram-size = 2048\n' | sudo tee /etc/systemd/zram-generator.conf.d/small.conf

# Lock CPU governor to performance (stock schedutil causes LLM latency spikes)
echo 'w /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor - - - - performance' | \
  sudo tee /etc/tmpfiles.d/cpu-governor.conf
```

### 5.3 Build llama.cpp

```bash
sudo pacman -S base-devel git cmake ninja vulkan-headers shaderc glslang vulkan-icd-loader spirv-headers
git clone https://github.com/ggml-org/llama.cpp && cd llama.cpp
cmake -B build -DGGML_VULKAN=ON
cmake --build build --config Release -j$(nproc)
```

### 5.4 Serve a model (daily driver)

```bash
GGML_VK_FORCE_MAX_ALLOCATION_SIZE=2000000000 ./build/bin/llama-server \
  -m ~/models/qwen3.5-35b-a3b-IQ2_M.gguf \
  -c 40960 -ngl 999 -fa \
  -ctk q4_0 -ctv q4_0 \
  --jinja --host 127.0.0.1 --api-key changeme
```

- `-ngl 999` = full GPU offload; `-fa` = flash attention; `--jinja` = proper chat templates.
- `--host 127.0.0.1` keeps the server on the machine. If LAN or Tailscale clients must connect, bind to that interface, keep ufw limited to those sources, and set `--api-key` to a secret that is not stored in this repository.
- **KV-cache caveat:** q4_0 KV is fine on 8-KV-head models but **collapses models with ≤ 4 KV heads** (perplexity blowups of 3–350×). Check `attention.head_count_kv` in the model metadata/llama-server log; if it's ≤ 4, use `-ctk q8_0 -ctv q8_0` instead.
- `-c 40960` is a solid daily context; 64K filled works on the reference deployment but TTFT becomes minutes.

For autostart as a headless service, drop it into a unit:

```ini
# /etc/systemd/system/llama-server.service
[Unit]
Description=llama.cpp server (Vulkan)
After=network-online.target

[Service]
User=YOURUSER
Environment=GGML_VK_FORCE_MAX_ALLOCATION_SIZE=2000000000
ExecStart=/home/YOURUSER/llama.cpp/build/bin/llama-server -m /home/YOURUSER/models/qwen3.5-35b-a3b-IQ2_M.gguf -c 40960 -ngl 999 -fa -ctk q4_0 -ctv q4_0 --jinja --host 127.0.0.1 --api-key changeme
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

### 5.5 Model picks (measured on this hardware)

| Model | Quant | Gen @24 CU | Gen @40 CU | VRAM @4K | Notes |
|---|---|---|---|---|---|
| **qwen3.5:9b** — safe production default | Q4_K_M | 23.1 tok/s | **31.1 tok/s** | 7.9 GiB | 100% quality score, runs to 64K filled context, big headroom beside OS/services |
| **Qwen3.5-35B-A3B** — speed pick (MoE) | IQ2_M | 59.5 tok/s | **78.7 tok/s** | 12.3 GiB | Decodes at its 3B *active* param count; ~13.1 GiB total system budget @4K; 64K filled possible (16.6 tok/s) |

Reference numbers: llama.cpp direct, Vulkan, governor 1500 MHz. 40-CU median across 11 models: **1.32× gen / 1.50× prefill** — and dense models actually gain the most from the unlock: qwq-32b +55% (9.6→14.9), mistral-small-3.2 +58% (11.6→18.3), deepseek-r1:14b +43% (21.2→30.4), versus +14–32% for the MoE models. (Rule of thumb on this scalar-ALU GPU: MoE models decode at ~active-parameter speed — that's why the 35B-A3B outruns 14B dense models.)

### 5.6 Go headless

```bash
sudo systemctl set-default multi-user.target    # text console on boot, frees ~1 GB RAM
sudo reboot
# (reversible: sudo systemctl set-default graphical.target)
```

Everything still works over SSH; keep the DP adapter in a drawer for BIOS sessions. Optional QoL: Samba for file copies from the Mac.

---

## Monitoring — BC250 Telemetry

onlinermm/BC250-Telemetry — VRM/PMBus telemetry over I2C + a web dashboard, with MangoHud/CoolerControl sensor integration. Ideal for a headless box.

```bash
git clone https://github.com/onlinermm/BC250-Telemetry && cd BC250-Telemetry
sudo ./install.sh                 # base install: board power, temps, web dashboard
sudo ./install.sh --memory-temp   # OPT-IN: per-chip GDDR6 temps via SMU/UMC MR3
```

**The `--memory-temp` flag is P3.00-BIOS-only — you're on P3.00 (modded), so it's valid for you.** If you ever move off P3.00, don't enable it. It patches SMU firmware at boot to expose the temperature registers (all 8 Micron GDDR6 chips + average + hotspot).

Watch during Phase 4 testing especially: board power vs. the crash-mode table, GPU edge temp, and (with memory-temp) per-chip RAM spread — one chip running >10 °C above its siblings is a known early-warning pattern.

---

## Quick reference — limits, verification, rollback

**Hard limits**

| Limit | Value |
|---|---|
| GPU clock | ≤ 2300 MHz, never 2400 (OCP hard lock, power-cable-pull recovery) |
| GPU voltage @ 2300 MHz | ≤ 1000 mV |
| Community sweet spot | 1500 MHz / 900 mV (your operating point at stock) |
| CPU Vid (if ever overclocking) | ≤ 1.325 V — brick limit |
| J1000 8-pin | melts under sustained >250 W → use J2000/J2001 supplemental for 40-CU daily |
| GPU thermal throttle | 85 °C (stock BIOS) |

**Verification one-liners**

```bash
dmesg | grep active_cu_number                              # 40 CUs
RADV_DEBUG=info vulkaninfo --summary 2>&1 | grep num_cu     # 40 CUs
nproc                                                       # 16 threads
cpupower idle-info                                          # C-states on CPUs 12–15
cat /sys/module/ttm/parameters/pages_limit                  # 4194304
cat /sys/class/drm/card*/device/pp_dpm_sclk                 # sane GPU clocks (post fix-freq)
systemctl status cyan-skillfish-governor-smu --no-pager     # governor running
```

**Rollback (everything in this guide is reversible)**

```bash
# 40-CU off:
sudo rm /etc/modprobe.d/bc250-40cu.conf && sudo mkinitcpio -P && sudo reboot
#   or live-manager: sudo ./bc250-cu-live-manager.sh stock-dispatch

# 8-core off: cold boot (poweroff) reverts to 0x77 automatically;
#   remove persistence with: sudo systemctl disable bc250-8core-unlock (unit from 'install')

# ACPI fix: sudo ./bc250-acpi-fix.sh revert
# BIOS: reflash stock BC250_3.00.ROM via the same USB method
```

---

## Key references

| Resource | URL |
|---|---|
| elektricM BC-250 docs (pinouts, flashing, VRAM) | https://elektricm.github.io/amd-bc250-docs/ |
| Modded BIOS ROMs (TuxThePenguin0) | https://gitlab.com/TuxThePenguin0/bc250-bios/ |
| EFI flasher package (kenavru) | https://github.com/kenavru/BC-250 |
| 8-core + 40-CU unlock tool, ACPI fix (GabriWar) | https://github.com/GabriWar/bc250-core-cu-unlock |
| Unified ACPI fix (e-tho) | https://github.com/e-tho/bc250-acpi-fix |
| 40-CU unlock, CU maps/health scripts (duggasco) | https://github.com/duggasco/bc250-40cu-unlock |
| CachyOS unlock toolkit (gennro) | https://github.com/gennro/bc250-toolkit |
| Live CU manager TUI (WinnieLV) | https://github.com/WinnieLV/bc250-cu-live-manager |
| AI stack reference — Vulkan llama.cpp, ttm tuning, benchmarks (akandr) | https://github.com/akandr/bc250 |
| Telemetry dashboard (onlinermm) | https://github.com/onlinermm/BC250-Telemetry |
| PSU adapter (mosfetparty) | https://github.com/mosfetparty/bc250-psu-adapter |
| Community guide (katzzero) | https://github.com/katzzero/bc250-unofficial-community-guide |
| tfabris build log (fan, power, FurMark procedure) | https://github.com/tfabris/BC-250 |
| Scooper tool | https://www.printables.com/model/1282906-bc-250-scooper |
| Minimal Case | https://makerworld.com/en/models/2265796-bc-250-minimal-case |
| MKUU+ case remix | makerworld.com/en/models/3021754 · printables.com/model/1835961 |
| Universal screw-mount remix (jinson) | makerworld.com/en/models/3199391 |
| CachyOS download / wiki | https://cachyos.org/download · https://wiki.cachyos.org |
