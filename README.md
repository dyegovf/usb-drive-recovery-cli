# USB Drive Recovery & Formatting Tool (CLI)

An interactive Bash CLI utility to repair corrupted partition tables, scan/isolate bad sectors, and format USB flash drives and external SSDs on Linux.

---

## Key Features

- **System Drive Protection:** Hardcoded safety locks block operations on internal NVMe drives (`nvme*`), loop devices (`loop*`), and empty inputs to prevent accidental OS destruction.
- **Partition Table Repair:** Unmounts active partitions, zeroes out the first 100 MB (`dd`) to wipe corrupted headers, and creates a clean GPT partition table (`parted`).
- **Multi-Filesystem Support:** Supports **exFAT** (cross-platform default), **NTFS** (Windows/Linux), and **Ext4** (Linux native).
- **Bad Sector Scanning & Isolation:** Optional `badblocks` scan that automatically maps and isolates damaged sectors when formatting as Ext4 (`mkfs.ext4 -l`).
- **Smart Label Handling:** Automatically detects existing volume labels and sanitizes user input to comply with filesystem character limits (11 chars).

---

## Prerequisites

Install the required disk and filesystem utilities on Debian/Ubuntu-based distributions:

```bash
sudo apt update
sudo apt install -y parted exfatprogs ntfs-3g e2fsprogs util-linux
```

---

## Installation & Usage

1. **Clone the repository and make the script executable:**
   ```bash
   git clone https://github.com ~/scripts
   chmod +x ~/scripts/usb_repair.sh
   ```

2. **Run the recovery tool:**
   ```bash
   ~/scripts/usb_repair.sh
   ```

3. **Follow the interactive prompts:**
   - Enter the target disk identifier shown in `lsblk` (e.g., `sda`, without the partition number).
   - Confirm or customize the volume label.
   - Choose the target filesystem (`1) exFAT`, `2) NTFS`, or `3) Ext4`).
   - Optionally run a `badblocks` surface scan.
   - Type `YES` in uppercase to execute the wipe and format.

---

## License

This project is open-source and available under the [ISC License](LICENSE).
