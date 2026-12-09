#!/usr/bin/env bash
set -euo pipefail

# Safe HDD diagnostic, full zero-fill (GNU ddrescue /dev/zero), and optional reformat wrapper.

usage() {
  cat <<EOF
Usage:
  sudo $0 <target_disk_device> [log_directory]

Example:
  sudo $0 /dev/sdb ./hdd_repair_logs
EOF
  exit 1
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage
fi

TARGET_INPUT="$1"
LOG_DIR="${2:-./hdd_repair_logs}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: Run this script with sudo (root privileges required)." >&2
  exit 1
fi

for cmd in ddrescue ddrescuelog smartctl lsblk findmnt wipefs parted blockdev readlink timeout grep awk; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: Required command '$cmd' is not installed." >&2
    echo "Install tools with: sudo apt update && sudo apt install -y gddrescue smartmontools parted ntfs-3g e2fsprogs util-linux" >&2
    exit 1
  fi
done

if [[ ! -b "$TARGET_INPUT" ]]; then
  echo "Error: '$TARGET_INPUT' is not a valid block device." >&2
  exit 1
fi

DEV="$(readlink -f "$TARGET_INPUT")"
DEV_TYPE="$(lsblk -dn -o TYPE "$DEV" 2>/dev/null || true)"
if [[ "$DEV_TYPE" != "disk" ]]; then
  echo "Error: '$DEV' has type '$DEV_TYPE'. Pass the whole disk (e.g. /dev/sdb), not a partition." >&2
  exit 1
fi

# Protect active OS root / boot disks.
for mp in / /boot /boot/efi /home; do
  MP_SRC="$(findmnt -n -o SOURCE "$mp" 2>/dev/null || true)"
  if [[ -n "$MP_SRC" ]]; then
    MP_PARENT="$(lsblk -no PKNAME "$MP_SRC" 2>/dev/null | head -n1 || true)"
    if [[ "$MP_SRC" == "$DEV" ]] || [[ -n "$MP_PARENT" && "/dev/$MP_PARENT" == "$DEV" ]]; then
      echo "Error: '$DEV' backs system mount '$mp' ($MP_SRC). Refusing to touch OS disk." >&2
      exit 1
    fi
  fi
done

# Unmount any auto-mounted partitions on the target disk before wiping.
while IFS= read -r line; do
  PART_NAME="$(awk '{print $1}' <<<"$line")"
  PART_MP="$(awk '{$1=""; sub(/^ /, ""); print}' <<<"$line")"
  if [[ -n "$PART_MP" ]]; then
    echo "Unmounting '/dev/$PART_NAME' from '$PART_MP'..."
    umount "/dev/$PART_NAME"
  fi
done < <(lsblk -nr -o NAME,MOUNTPOINT "$DEV")

mkdir -p "$LOG_DIR"
LOG_DIR="$(readlink -f "$LOG_DIR")"
MAP_FILE="$LOG_DIR/zero_fill.map"
SMART_BEFORE="$LOG_DIR/smart_before.txt"
SMART_AFTER="$LOG_DIR/smart_after.txt"

collect_smart() {
  local out_file="$1"
  set +e
  timeout 15 smartctl -a "$DEV" >"$out_file" 2>&1
  local rc=$?
  if [[ $rc -ne 0 ]] && grep -qiE "Unknown USB bridge|Please specify device type|Unable to detect device type" "$out_file"; then
    timeout 15 smartctl -d sat -a "$DEV" >"$out_file" 2>&1
    rc=$?
  fi
  set -e
  return 0
}

print_smart_summary() {
  local file="$1"
  grep -E "Model Family|Device Model|Serial Number|User Capacity|overall-health|Reallocated_Sector_Ct|Reported_Uncorrect|Reallocated_Event_Count|Current_Pending_Sector|Offline_Uncorrectable|UDMA_CRC_Error_Count|Command_Timeout" "$file" || echo "(Could not extract standard SMART attributes; inspect $file)"
}

TRAN_TYPE="$(lsblk -dn -o TRAN "$DEV" 2>/dev/null || true)"
echo "============================================================"
echo "Target Disk Information:"
lsblk -d -o NAME,SIZE,MODEL,SERIAL,TRAN "$DEV"
echo "Log Directory : $LOG_DIR"
echo "Zero-Fill Map : $MAP_FILE"
echo "============================================================"

if [[ "$TRAN_TYPE" != "usb" ]]; then
  echo "WARNING: Transport type is '$TRAN_TYPE' (not 'usb'). Double-check this is NOT an internal system drive!"
fi

echo ""
echo ">>> Reading BEFORE SMART diagnostics..."
collect_smart "$SMART_BEFORE"
print_smart_summary "$SMART_BEFORE"

echo ""
echo "WARNING: ALL DATA on '$DEV' will be PERMANENTLY ERASED (zero-filled)."
read -r -p "Type ERASE-AND-REPAIR to start zero-fill: " CONFIRM
if [[ "$CONFIRM" != "ERASE-AND-REPAIR" ]]; then
  echo "Aborted by user."
  exit 0
fi

echo ""
echo ">>> Starting zero-fill: ddrescue --force /dev/zero $DEV $MAP_FILE"
set +e
ddrescue --force /dev/zero "$DEV" "$MAP_FILE"
ZERO_EXIT=$?
set -e

echo ""
echo "Zero-fill finished with exit code: $ZERO_EXIT"
echo ">>> Map summary (ddrescuelog -t):"
ddrescuelog -t "$MAP_FILE" || true
echo ""
echo ">>> Raw map file ($MAP_FILE):"
cat "$MAP_FILE" || true

echo ""
echo ">>> Reading AFTER SMART diagnostics..."
collect_smart "$SMART_AFTER"
print_smart_summary "$SMART_AFTER"

echo ""
read -r -p "Do you want to wipe signatures and create a fresh GPT partition + format '$DEV'? [y/N]: " DO_FMT
if [[ "$DO_FMT" =~ ^[Yy]$ ]]; then
  read -r -p "Choose filesystem (ext4 / ntfs): " FS_CHOICE
  case "${FS_CHOICE,,}" in
    ext4|ntfs)
      wipefs -a "$DEV"
      parted -s "$DEV" mklabel gpt mkpart primary 1MiB 100%
      partprobe "$DEV" || true
      sleep 2
      PART_DEV="$(lsblk -nr -o PATH "$DEV" | sed -n '2p')"
      if [[ -z "$PART_DEV" ]]; then
        echo "Error: Could not find new partition on '$DEV'." >&2
        exit 1
      fi
      if [[ "${FS_CHOICE,,}" == "ext4" ]]; then
        mkfs.ext4 -L REPAIRED_HDD "$PART_DEV"
      else
        mkfs.ntfs -f -L REPAIRED_HDD "$PART_DEV"
      fi
      echo "Formatted '$PART_DEV' as ${FS_CHOICE,,} successfully."
      ;;
    *)
      echo "Skipped formatting (invalid choice '$FS_CHOICE')."
      ;;
  esac
fi

echo ""
echo "============================================================"
echo "Repair check complete. Logs saved in '$LOG_DIR':"
echo "  - $SMART_BEFORE"
echo "  - $SMART_AFTER"
echo "  - $MAP_FILE"
echo "============================================================"
