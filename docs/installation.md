# Install to internal storage

Boot the USB image first. Attach a keyboard and switch to the
[admin console](local-console.md) with `Ctrl+Alt+F2`. On first use, set the local
`admin` password and log in.

List whole disks:

    lsblk -d -o NAME,SIZE,MODEL,TYPE,TRAN

Identify the machine's **internal storage** carefully, then run:

    kiosk-install /dev/DEVICE

Internal storage might be `/dev/mmcblk0`, `/dev/nvme0n1`, or `/dev/sda`.
**Warning:** `kiosk-install` completely erases the selected disk. It displays
the disk and requires you to type the exact device path again before it
proceeds.

The installer creates a 1 GiB UEFI system partition and uses the rest of the
disk for an ext4 root filesystem. It installs the same managed kiosk system
with systemd-boot.

When installation completes, run `reboot` and remove the USB drive during
reboot. The tablet should then boot from internal storage. Local admin
password changes, Wi-Fi connections, logs, and other state persist there.

If using [automatic Bluetooth pairing](bluetooth.md), put configured devices
back into pairing mode after installation. Pairing state from the live USB is
not copied to internal storage.
