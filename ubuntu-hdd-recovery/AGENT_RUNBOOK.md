# Autonomous Ubuntu Agent Runbook — Failing 2.5" SATA HDD Recovery (`GNU ddrescue`)

> **INSTRUCTION FOR AI AGENT:** Read this entire runbook first, then execute **Phase 1 immediately** on this Ubuntu machine without asking unnecessary questions. Communicate with the user in **Egyptian Arabic** wrapped in `<div dir="rtl">...</div>`. Never touch or write to the failing drive.

---

## 1. Incident & Hardware Context

- **Host Machine:** Dell Latitude 5591 running Ubuntu on a healthy **M.2 SSD** (this is the OS disk — do NOT touch it).
- **Failing Drive:** A removed internal **2.5" SATA mechanical HDD** that contains **important user files**.
- **Failure History Observed Earlier:**
  1. When installed inside the Dell Latitude 5591, it caused the Dell BIOS to hang on a black screen after the Dell logo (even blocking `F2` / `F12`). Removing it immediately restored normal Ubuntu boot from the M.2 SSD.
  2. When connected to Windows via a USB-to-SATA adapter, it threw 15+ consecutive `Event ID 51` (`paging operation`) read errors and dropped off USB (`Device Descriptor Request Failed`).
  3. When connected to Windows via direct SATA, it stalled the Windows disk/SATA controller (`Get-Disk` / `wmic` hung indefinitely) — a classic symptom of severe bad sectors or a `BSY` / firmware lock.
  4. **Acoustic check:** The drive spins quietly with **no loud clicking/knocking**, which makes a careful `ddrescue` imaging attempt worthwhile **if and only if** it stays stable enough over USB-to-SATA after Ubuntu boots.

---

## 2. Hard Non-Negotiable Safety Rules

1. **NEVER write to the failing drive:** NEVER run `fsck`, `e2fsck`, `chkdsk`, `ntfsfix`, `mkfs`, `fdisk` write, `parted` write, or `format` on the failing source disk.
2. **NEVER mount the failing drive read-write:** If Ubuntu auto-mounts any partition from the failing drive, immediately `umount` it before running `ddrescue`.
3. **NEVER target the OS disk:** Verify with `findmnt -n -o SOURCE /` and `lsblk` that the target source device `/dev/sdX` is NOT the M.2 SSD hosting `/`.
4. **ALWAYS image to a file (`rescue.img`), NEVER copy files directly:** Direct file copying retries bad sectors repeatedly and kills the drive. Image once to `<DEST>/rescue.img` with `<DEST>/rescue.map`, then work **only** on `rescue.img`.
5. **ALWAYS confirm device path and destination path with the user** right before running `ddrescue` (after showing exact `MODEL`, `SIZE`, `SERIAL`, and destination free space).
6. **STOP IMMEDIATELY and recommend a professional `PC-3000` data recovery lab** if any of the stop conditions in **Phase 3** occur.

---

## 3. Execution Workflow

### Phase 1 — Prepare Environment & Baseline (Run Immediately)

Run these commands now to install tools, inspect existing disks (so we know what is ALREADY attached before plugging the failing HDD), and check available backup space:

```bash
sudo apt update && sudo apt install -y gddrescue smartmontools testdisk kpartx
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,MOUNTPOINT
df -hT
findmnt -n -o SOURCE /
```

Check `df -hT` output carefully:
- Determine how much free space exists on healthy storage (external backup drive or internal partition).
- A 2.5" HDD image (`rescue.img`) needs free space **greater than or equal to the full raw size of the failing drive** (e.g. ~500 GB or ~1 TB).
- If there is NOT enough free space on any currently connected healthy drive, inform the user immediately in Egyptian Arabic and ask them to connect a healthy external drive with enough free space before plugging in the failing HDD.

---

### Phase 2 — Connect & Safely Identify the Failing HDD

Ask the user to plug in the failing 2.5" HDD via **USB-to-SATA** (prefer a USB 3.0 port or a powered adapter), wait ~10 seconds, and reply when plugged in.

Once the user confirms it is plugged in, run:

```bash
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,MOUNTPOINT
sudo dmesg -T | tail -n 40
```

Then:
1. Identify the **newly appeared** disk (e.g. `/dev/sdX` — verify by comparing against the Phase 1 `lsblk` baseline and double-checking it is NOT the OS root disk from `findmnt -n -o SOURCE /`).
2. **Unmount any auto-mounted partitions** on `/dev/sdX` immediately (do NOT skip this):
   ```bash
   lsblk -nr -o NAME,MOUNTPOINT /dev/sdX
   # For every mounted partition (e.g. /dev/sdX1):
   sudo umount /dev/sdX1
   ```
3. Run a **10-second time-bounded** basic identify check (never let `smartctl` hang indefinitely, and do NOT run a SMART self-test):
   ```bash
   sudo timeout 10 smartctl -i /dev/sdX || true
   ```

---

### Phase 3 — Stability Decision Gate (CRITICAL)

Evaluate what happened in Phase 2:

- **STOP & ABORT IMMEDIATELY** if:
  - The user reports audible clicking / knocking / screeching from the drive.
  - `/dev/sdX` never enumerates in `lsblk`, or `dmesg` shows repeated `USB disconnect` / `reset high-speed USB device` / `I/O error` loops where the drive drops every few seconds.
  - `ddrescue` later stays stuck at `0 B/s` rescued for several minutes or the drive repeatedly disconnects.
  - **Action when stopped:** Tell the user clearly in Egyptian Arabic to unplug the drive immediately and **not** power it on again at home, and take it to a specialized data recovery lab equipped with `PC-3000` (since the drive's important files are at risk).

- **PROCEED TO PHASE 4** if `/dev/sdX` stays visible in `lsblk` without dropping off USB and there is a destination `<DEST>` with sufficient free space.

---

### Phase 4 — Run 2-Pass `GNU ddrescue` Imaging

1. Show the user:
   - Exact source disk (`/dev/sdX`, model, size).
   - Exact destination folder (`<DEST>`) and available free space.
   - Ask for a quick **YES** confirmation before starting.
2. Run **Pass 1** (fast copy skipping bad sectors first, using `recover_hdd.sh` or direct command with `rescue.map` so it can always be paused with `Ctrl+C` and resumed):

```bash
mkdir -p "<DEST>"
# Option A: Use the repo's safety wrapper script (recommended):
sudo ./recover_hdd.sh /dev/sdX "<DEST>"

# Option B: Direct commands (if running step-by-step):
# Pass 1 — fast pass, skip bad areas (-n) so healthy data is saved first:
sudo ddrescue -f -n /dev/sdX "<DEST>/rescue.img" "<DEST>/rescue.map"
```

3. Monitor Pass 1 progress (`rescued`, `non-trimmed`, `bad-sector`, `current rate`).
   - If the drive drops off USB mid-run: unplug USB, wait 10 seconds, reconnect, confirm the new `/dev/sdX` (the letter might change!), unmount any auto-mounts, and **resume using the exact same `rescue.img` and `rescue.map`**.
   - If the beginning of the disk is heavily damaged and stalling Pass 1, try reading in reverse (`-R`):
     ```bash
     sudo ddrescue -f -n -R /dev/sdX "<DEST>/rescue.img" "<DEST>/rescue.map"
     ```
4. Once Pass 1 finishes, run **Pass 2** (scrape & retry remaining bad sectors with 3 retries, using the exact same `rescue.map`):

```bash
sudo ddrescue -d -r3 /dev/sdX "<DEST>/rescue.img" "<DEST>/rescue.map"
```

*(Note: If the USB-to-SATA bridge rejects `-d` direct disc access, re-run without `-d`:)*

```bash
sudo ddrescue -r3 /dev/sdX "<DEST>/rescue.img" "<DEST>/rescue.map"
```

---

### Phase 5 — Disconnect Failing HDD & Extract Files from `rescue.img`

1. As soon as `ddrescue` finishes (or recovers enough healthy data), **tell the user to physically unplug the failing HDD** so it is completely safe.
2. Inspect partitions inside `<DEST>/rescue.img` (never on `/dev/sdX`):

```bash
fdisk -l "<DEST>/rescue.img"
LOOP_DEV=$(sudo losetup -r -fP --show "<DEST>/rescue.img")
echo "Loop device: $LOOP_DEV"
lsblk "$LOOP_DEV"
```

3. Mount partitions **strictly read-only** and inspect/copy important files:

```bash
sudo mkdir -p /mnt/recovered

# If Linux ext4 partition:
sudo mount -o ro,noload "${LOOP_DEV}p1" /mnt/recovered

# If Windows NTFS partition:
# sudo mount -t ntfs-3g -o ro "${LOOP_DEV}p1" /mnt/recovered
```

*(Replace `p1` with whichever partition `lsblk "$LOOP_DEV"` lists, e.g. `p1`, `p2`, `p3`.)*

4. Check `/mnt/recovered` (`ls -la /mnt/recovered`), verify the user's important folders/files are readable, and copy them to a safe folder on the healthy drive (e.g. `rsync -avh --progress /mnt/recovered/... <SAFE_EXPORT_DIR>/`).
5. **If `mount` fails** because the partition table or superblock was damaged, do NOT repair the live image recklessly; run `testdisk` or `photorec` on `<DEST>/rescue.img` (or make a copy/overlay first if attempting `testdisk` partition table recovery):

```bash
testdisk "<DEST>/rescue.img"
# Or file carving by file type:
# photorec "<DEST>/rescue.img"
```

---

### Phase 6 — Cleanup & Final Report

1. Unmount and detach the read-only loop device cleanly:

```bash
sudo umount /mnt/recovered || true
sudo losetup -d "$LOOP_DEV" || true
```

2. Report clearly to the user in **Egyptian Arabic** (`<div dir="rtl">...</div>`):
   - Total bytes/percentage rescued vs bad areas from `rescue.map`.
   - Exact path where the recovered files (and/or `rescue.img`) are saved.
   - Any files/directories that could not be read due to bad sectors.
