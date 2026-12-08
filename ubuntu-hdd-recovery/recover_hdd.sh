#!/usr/bin/env bash
set -euo pipefail

# Safe 2-pass GNU ddrescue wrapper for recovering a failing HDD to an image file.

usage() {
  cat <<EOF
Usage:
  sudo $0 <source_block_device> <output_directory>

Example:
  sudo $0 /dev/sdb /media/user/BackupDrive/hdd_rescue
EOF
  exit 1
}

if [[ $# -ne 2 ]]; then
  usage
fi

SRC_INPUT="$1"
OUT_DIR="$2"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: Run this script with sudo (root privileges required for block device access)." >&2
  exit 1
fi

for cmd in ddrescue lsblk blockdev findmnt df readlink; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: Required command '$cmd' is not installed." >&2
    echo "Install tools with: sudo apt update && sudo apt install -y gddrescue smartmontools testdisk kpartx" >&2
    exit 1
  fi
done

if [[ ! -b "$SRC_INPUT" ]]; then
  echo "Error: '$SRC_INPUT' is not a valid block device." >&2
  exit 1
fi

SRC="$(readlink -f "$SRC_INPUT")"
DEV_TYPE="$(lsblk -dn -o TYPE "$SRC" 2>/dev/null || true)"
if [[ "$DEV_TYPE" != "disk" ]]; then
  echo "Error: '$SRC' has type '$DEV_TYPE'. Pass the whole disk (e.g. /dev/sdb), not a partition." >&2
  exit 1
fi

# Verify neither the disk nor any child partition is mounted (protects the OS root disk as well).
MOUNTED_POINTS="$(lsblk -nr -o MOUNTPOINT "$SRC" | awk 'NF' || true)"
if [[ -n "$MOUNTED_POINTS" ]]; then
  echo "Error: '$SRC' has mounted filesystems:" >&2
  echo "$MOUNTED_POINTS" >&2
  echo "Refusing to continue. Unmount all partitions on '$SRC' first, and verify it is NOT your OS disk." >&2
  exit 1
fi

ROOT_SRC="$(findmnt -n -o SOURCE / || true)"
if [[ -n "$ROOT_SRC" ]]; then
  ROOT_PARENT="$(lsblk -no PKNAME "$ROOT_SRC" 2>/dev/null | head -n1 || true)"
  if [[ -n "$ROOT_PARENT" && "/dev/$ROOT_PARENT" == "$SRC" ]] || [[ "$ROOT_SRC" == "$SRC" ]]; then
    echo "Error: '$SRC' appears to contain the active OS root ('/'). Aborting." >&2
    exit 1
  fi
fi

mkdir -p "$OUT_DIR"
OUT_DIR="$(readlink -f "$OUT_DIR")"
IMG="$OUT_DIR/rescue.img"
MAP="$OUT_DIR/rescue.map"

SRC_BYTES="$(blockdev --getsize64 "$SRC")"
AVAIL_BYTES="$(df -B1 --output=avail "$OUT_DIR" | tail -n1 | tr -d ' ')"

EXISTING_BYTES=0
if [[ -f "$IMG" ]]; then
  EXISTING_BYTES="$(stat -c '%s' "$IMG")"
fi

NEEDED_BYTES=$(( SRC_BYTES > EXISTING_BYTES ? SRC_BYTES - EXISTING_BYTES : 0 ))
if (( AVAIL_BYTES < NEEDED_BYTES )); then
  echo "Error: Not enough free space in '$OUT_DIR'." >&2
  echo "Source size: $SRC_BYTES bytes | Existing image: $EXISTING_BYTES bytes | Available: $AVAIL_BYTES bytes" >&2
  exit 1
fi

echo "============================================================"
echo "Source Device Information:"
lsblk -d -o NAME,SIZE,MODEL,SERIAL,TRAN "$SRC"
echo "Output Image : $IMG"
echo "Map File     : $MAP"
echo "============================================================"
echo "WARNING: Make sure the source above is the FAILING drive."
echo "You can press Ctrl+C anytime; re-running with the same output"
echo "directory will resume automatically from '$MAP'."
echo ""
read -r -p "Type YES to start Pass 1 (fast copy skipping bad sectors): " CONFIRM
if [[ "$CONFIRM" != "YES" ]]; then
  echo "Aborted by user."
  exit 0
fi

echo ""
echo ">>> Starting Pass 1: ddrescue -f -n $SRC $IMG $MAP"
set +e
ddrescue -f -n "$SRC" "$IMG" "$MAP"
PASS1_EXIT=$?
set -e

echo ""
echo "Pass 1 finished with exit code: $PASS1_EXIT"
echo "You can inspect '$MAP' or stop here if the drive is getting unstable."
read -r -p "Proceed to Pass 2 (direct access retry -d -r3)? [y/N]: " RUN_PASS2

if [[ "$RUN_PASS2" =~ ^[Yy]$ ]]; then
  echo ">>> Starting Pass 2: ddrescue -d -r3 $SRC $IMG $MAP"
  set +e
  ddrescue -d -r3 "$SRC" "$IMG" "$MAP"
  PASS2_EXIT=$?
  set -e
  if [[ "$PASS2_EXIT" -ne 0 ]]; then
    echo ""
    echo "Pass 2 exited with code $PASS2_EXIT."
    echo "If your USB-to-SATA adapter rejects '-d' (direct access), retry without '-d':"
    echo "  sudo ddrescue -r3 \"$SRC\" \"$IMG\" \"$MAP\""
  fi
fi

echo ""
echo "============================================================"
echo "Done. Disconnect the failing HDD now and work ONLY on '$IMG':"
echo "  LOOP_DEV=\$(sudo losetup -fP --show \"$IMG\")"
echo "  lsblk \"\$LOOP_DEV\""
echo "  sudo mkdir -p /mnt/recovered"
echo "  sudo mount -o ro,noload \"\${LOOP_DEV}p1\" /mnt/recovered"
echo "Or run: testdisk \"$IMG\""
echo "============================================================"
