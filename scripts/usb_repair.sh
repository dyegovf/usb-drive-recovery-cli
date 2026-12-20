#!/bin/bash

# ==============================================================================
# Script to repair partition table and format USB flash drive / external SSD
# ==============================================================================

set -e

echo "=================================================="
echo "      USB DRIVE RECOVERY & FORMATTING TOOL"
echo "=================================================="
echo ""
lsblk -o NAME,SIZE,TYPE,LABEL,MOUNTPOINT,MODEL
echo ""

read -p "Enter the DISK name (e.g., sda - WITHOUT the partition number): " DISK

# Remove /dev/ prefix if entered by user
DISK=${DISK#/dev/}
DEV_DISK="/dev/$DISK"
DEV_PART="/dev/${DISK}1"

# Safety lock to prevent wiping the main system drive
if [[ -z "$DISK" || "$DISK" == nvme* || "$DISK" == "loop"* ]]; then
    echo "ERROR: Invalid or protected device ($DISK)."
    exit 1
fi

if [ ! -b "$DEV_DISK" ]; then
    echo "ERROR: Device $DEV_DISK not found."
    exit 1
fi

# Detect current label from partition (if readable), fallback to USB_DRIVE
CURRENT_LABEL=$(lsblk -no LABEL "$DEV_PART" 2>/dev/null | grep -v '^$' | head -n 1 || true)
DEFAULT_LABEL=${CURRENT_LABEL:-USB_DRIVE}

read -p "Enter the volume label [$DEFAULT_LABEL]: " LABEL
LABEL=${LABEL:-$DEFAULT_LABEL}

# Sanitize label: remove invalid characters and trim to 11 chars (exFAT/FAT limit)
LABEL=$(echo "$LABEL" | tr -cd '[:alnum:]_-' | cut -c1-11)
LABEL=${LABEL:-USB_DRIVE}

echo ""
echo "Select the file system:"
while true; do
    echo "  1) exFAT (Default - Windows, Linux, macOS, TVs)"
    echo "  2) NTFS  (Windows and Linux)"
    echo "  3) Ext4  (Linux only - supports badblocks isolation)"
    read -p "Option: " FS_OPTION
    FS_OPTION=${FS_OPTION:-1}
    case "$FS_OPTION" in
        1|2|3) break ;;
        *) echo "Invalid option '$FS_OPTION'. Please choose 1, 2, or 3." ; echo "" ;;
    esac
done

read -p "Run bad sectors check (badblocks)? (Takes a long time) [y/N]: " RUN_BB
RUN_BB=${RUN_BB:-N}

echo ""
echo "--------------------------------------------------"
echo " SUMMARY:"
echo "  Target Device : $DEV_DISK ($DEV_PART)"
echo "  Volume Label  : $LABEL"
echo "--------------------------------------------------"
echo "WARNING: ALL DATA ON $DEV_DISK WILL BE PERMANENTLY ERASED!"
read -p "Type YES in uppercase to confirm: " CONFIRM

if [ "$CONFIRM" != "YES" ]; then
    echo "Operation canceled."
    exit 0
fi

echo ""
echo "[1/4] Unmounting partitions on $DEV_DISK..."
sudo umount -l ${DEV_DISK}* 2>/dev/null || true

echo "[2/4] Wiping corrupted partition table (zeroing first 100MB)..."
sudo dd if=/dev/zero of="$DEV_DISK" bs=1M count=100 status=progress
sync

echo "[3/4] Creating new GPT table and primary partition ($DEV_PART)..."
sudo parted -s "$DEV_DISK" mklabel gpt
sudo parted -s "$DEV_DISK" mkpart primary 0% 100%
sudo partprobe "$DEV_DISK"
sleep 2

BADBLOCKS_FILE="/tmp/badblocks_${DISK}.txt"
rm -f "$BADBLOCKS_FILE"

if [[ "$RUN_BB" =~ ^[Yy]$ ]]; then
    echo "[*] Scanning for bad sectors on $DEV_PART (please wait)..."
    if [ "$FS_OPTION" == "3" ]; then
        sudo badblocks -sv "$DEV_PART" > "$BADBLOCKS_FILE"
    else
        sudo badblocks -nsv "$DEV_PART"
    fi
fi

echo "[4/4] Formatting $DEV_PART as '$LABEL'..."
case "$FS_OPTION" in
    1)
        sudo mkfs.exfat -n "$LABEL" "$DEV_PART"
        ;;
    2)
        sudo mkfs.ntfs -f -L "$LABEL" "$DEV_PART"
        ;;
    3)
        if [ -s "$BADBLOCKS_FILE" ]; then
            sudo mkfs.ext4 -l "$BADBLOCKS_FILE" -L "$LABEL" "$DEV_PART"
        else
            sudo mkfs.ext4 -L "$LABEL" "$DEV_PART"
        fi
        ;;
esac

sync
echo ""
echo "=================================================="
echo " DONE! Unplug and replug your USB drive to use it."
echo "=================================================="

