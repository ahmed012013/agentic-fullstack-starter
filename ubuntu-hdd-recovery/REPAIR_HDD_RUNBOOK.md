# Autonomous Ubuntu Agent Runbook — HDD SMART Diagnostics, Zero-Fill Repair & Safe Reformat

> **INSTRUCTION FOR AI AGENT (DIRECT TERMINAL EXECUTION):**
> 1. Read this entire runbook first, then **EXECUTE ALL COMMANDS YOURSELF DIRECTLY IN YOUR TERMINAL TOOL** — do **NOT** print commands for the user to run or copy-paste manually.
> 2. Execute **Phase 1 immediately** in the terminal right now without waiting for the user to say "start".
> 3. Only pause and reply to the user when physical action is required (plugging/unplugging the Type-C cable), if `sudo` needs a password in their terminal, or for the single explicit `YES` confirmation right before running the destructive zero-fill on the verified `/dev/sdX`.
> 4. Always run non-interactive commands directly (do not run interactive `read -p` scripts unless you are in an interactive TTY).
> 5. Communicate with the user in **Egyptian Arabic** wrapped in `<div dir="rtl">...</div>`.

---

## 1. Context & Objective

- **Host Machine:** Dell Latitude 5591 running Ubuntu on its healthy internal **M.2 SSD** (this is the OS disk — NEVER touch it).
- **Target Drive:** The removed **2.5" SATA mechanical HDD** connected via the working **Type-C to Type-C** USB enclosure.
- **Data Status:** The user has **already rescued all important data** from this drive.
- **Goal:**
  1. Inspect SMART health BEFORE touching anything (`Reallocated_Sector_Ct`, `Current_Pending_Sector`, `Offline_Uncorrectable`, `UDMA_CRC_Error_Count`).
  2. Perform a full **Zero-Fill** (`ddrescue --force /dev/zero`) to force the drive firmware to test every sector and remap weak/pending sectors while mapping the exact byte offsets of any permanent bad areas (`zero_fill.map`).
  3. Re-inspect SMART health AFTER zero-fill and run verification (`ddrescuelog -t` + SMART short self-test / read check).
  4. Either cleanly partition & format the drive (Case A/B) OR give an honest engineering verdict to retire it (Case C) so it never breaks the laptop again.

---

## 2. Hard Non-Negotiable Safety Rules

1. **NEVER target the OS disk or any mounted disk:** Verify with `findmnt -n -o SOURCE /`, `findmnt -n -o SOURCE /boot || true`, and `lsblk` before/after plugging in.
2. **NEVER wipe or zero-fill without explicit user confirmation:** Always display the exact `/dev/sdX`, `MODEL`, `SIZE`, `SERIAL`, and `TRAN=usb`, and get explicit user confirmation before running `repair_hdd.sh` or `ddrescue /dev/zero`.
3. **Unmount any auto-mounted partitions** on `/dev/sdX` before reading SMART tests or zero-filling.
4. **Stop immediately if the drive disconnects repeatedly or clicks loudly:** If `dmesg` shows continuous `USB disconnect` loops or `0 B/s` progress for several minutes, do not keep hammering it — declare physical failure cleanly.

---

## 3. Execution Workflow

### Phase 1 — Install Tools & Capture Baseline (Run Immediately)

Run these commands right away to ensure tools are installed and record the baseline of healthy disks **before** the target drive is plugged in:

```bash
sudo apt update && sudo apt install -y gddrescue smartmontools parted ntfs-3g e2fsprogs util-linux
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,MOUNTPOINT
findmnt -n -o SOURCE /
```

---

### Phase 2 — Connect Drive & Read BEFORE SMART Report

Ask the user to plug in the 2.5" SATA HDD using the **Type-C to Type-C** cable/enclosure, wait ~10 seconds, and reply when ready.

Once connected, run:

```bash
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,MOUNTPOINT
sudo dmesg -T | tail -n 30
```

1. Identify the **newly appeared** USB disk (`/dev/sdX`) and verify `TRAN=usb` and that it is NOT the M.2 SSD hosting `/`.
2. Unmount any auto-mounted partitions on `/dev/sdX`:
   ```bash
   lsblk -nr -o NAME,MOUNTPOINT /dev/sdX
   # For each mounted partition:
   # sudo umount /dev/sdX1
   ```
3. Read the **BEFORE** SMART report (with `-d sat` fallback if the USB-to-SATA bridge requires SAT passthrough):
   ```bash
   mkdir -p ./hdd_repair_logs
   sudo timeout 15 smartctl -a /dev/sdX > ./hdd_repair_logs/smart_before.txt 2>&1 || \
     sudo timeout 15 smartctl -d sat -a /dev/sdX > ./hdd_repair_logs/smart_before.txt 2>&1 || true
   grep -E "Model|Serial|Capacity|overall-health|Reallocated_Sector_Ct|Reported_Uncorrect|Reallocated_Event_Count|Current_Pending_Sector|Offline_Uncorrectable|UDMA_CRC_Error_Count|Command_Timeout" ./hdd_repair_logs/smart_before.txt || cat ./hdd_repair_logs/smart_before.txt
   ```
4. Show the user the key SMART numbers (`5`, `196`, `197`, `198`, `199`) and ask for explicit confirmation to **erase and zero-fill** `/dev/sdX` (`MODEL`, `SIZE`, `SERIAL`).

---

### Phase 3 — Full Zero-Fill & Bad-Sector Remapping (Run Directly in Terminal)

Once the user gives explicit `YES` confirmation for `/dev/sdX`, **run Option A directly in your terminal tool** (non-interactive, avoids `read -p` TTY hangs):

```bash
# Option A (Preferred for AI Agent in terminal): Direct non-interactive ddrescue zero-fill
mkdir -p ./hdd_repair_logs
sudo ddrescue --force /dev/zero /dev/sdX ./hdd_repair_logs/zero_fill.map

# Option B (For manual interactive TTY use only):
# chmod +x ./repair_hdd.sh && sudo ./repair_hdd.sh /dev/sdX ./hdd_repair_logs
```

Notes during Zero-Fill:
- `ddrescue --force /dev/zero` writes zeros across every sector and forces the drive's firmware to test and reallocate any `Current_Pending_Sector` entries, while logging any unreadable/unwritable regions in `./hdd_repair_logs/zero_fill.map`.
- If the USB adapter disconnects mid-run: unplug/wait 10s/reconnect, verify the new `/dev/sdX` via `lsblk`, unmount any auto-mounts, and **resume using the exact same `./hdd_repair_logs/zero_fill.map`**.
- If write speed collapses to `0 B/s` for minutes or USB drops repeatedly in `dmesg`, stop and jump to **Phase 5 — Case C**.

---

### Phase 4 — Post-Repair SMART Check & Verification

After zero-fill finishes, inspect the map log and re-read SMART:

```bash
ddrescuelog -t ./hdd_repair_logs/zero_fill.map
cat ./hdd_repair_logs/zero_fill.map

sudo timeout 15 smartctl -a /dev/sdX > ./hdd_repair_logs/smart_after.txt 2>&1 || \
  sudo timeout 15 smartctl -d sat -a /dev/sdX > ./hdd_repair_logs/smart_after.txt 2>&1 || true
grep -E "overall-health|Reallocated_Sector_Ct|Reported_Uncorrect|Reallocated_Event_Count|Current_Pending_Sector|Offline_Uncorrectable|UDMA_CRC_Error_Count" ./hdd_repair_logs/smart_after.txt || true
```

If the drive survived zero-fill cleanly, run a quick SMART short self-test (takes ~2 minutes) to confirm heads & servo pass:

```bash
sudo smartctl -t short /dev/sdX || sudo smartctl -d sat -t short /dev/sdX || true
# Wait ~120s, then check result:
sudo smartctl -l selftest /dev/sdX || sudo smartctl -d sat -l selftest /dev/sdX || true
```

*(Optional thorough read check if user wants extra confidence: `sudo badblocks -sv -b 4096 /dev/sdX` — read-only non-destructive check after zero-fill.)*

---

### Phase 5 — Final Verdict & Action (Choose Strictly Based on Evidence)

Report the exact BEFORE vs AFTER SMART numbers and `zero_fill.map` summary in **Egyptian Arabic**, and apply one of these three verdicts:

#### Case A — Repaired / Healthy Enough for Secondary Use
**Criteria:** `zero_fill.map` shows **0 bad areas** (`non-tried=0`, `bad-sector=0`), `Current_Pending_Sector = 0`, `Offline_Uncorrectable = 0`, SMART `PASSED`, and `short` self-test passed.
- Ask the user whether they want it formatted as `ext4` (Linux) or `NTFS` (Windows/Linux), then cleanly partition and format:
  ```bash
  sudo wipefs -a /dev/sdX
  sudo parted -s /dev/sdX mklabel gpt mkpart primary 1MiB 100%
  # For ext4:
  sudo mkfs.ext4 -L REPAIRED_HDD /dev/sdX1
  # Or for NTFS:
  # sudo mkfs.ntfs -f -L REPAIRED_HDD /dev/sdX1
  ```
- **Still warn the user:** Because this drive previously had failures/reallocated sectors, only use it for non-critical secondary storage (or keep backups elsewhere).

#### Case B — Localized Bad Region Only
**Criteria:** `zero_fill.map` shows **one small contiguous bad zone** (e.g., all bad bytes inside the first few GB or last few GB) and the rest of the drive wrote cleanly.
- Calculate the exact GB range of the bad zone from `zero_fill.map`, explain it to the user, and offer to create a partition that **skips** that bad region completely (with a generous safety margin before/after) for non-critical scratch/external use only — **do NOT put it back inside the Dell Latitude 5591** if the beginning of the disk or BIOS detection area was affected.

#### Case C — Physically Failing / Unrepairable
**Criteria:** Any of:
- Multiple scattered bad zones in `zero_fill.map`.
- `Current_Pending_Sector` or `Offline_Uncorrectable` remains `> 0` or grows, or `Reallocated_Sector_Ct` keeps spiking, or SMART reports `FAILED`.
- Repeated USB disconnects / `I/O error` / `0 B/s` hangs during zero-fill.
- **Action:** Be 100% honest with the user in Egyptian Arabic: the magnetic surface/heads are physically failing, software cannot fix physical media degradation, and they should **retire the drive** and **never reinstall it into the Dell Latitude 5591**.
