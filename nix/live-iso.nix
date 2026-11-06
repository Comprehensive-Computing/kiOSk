{ config, lib, pkgs, modulesPath, installedSystem, ... }:

let
  kioskInstall = pkgs.writeShellScriptBin "kiosk-install" ''
    set -euo pipefail

    if [ "$(id -u)" -ne 0 ]; then
      exec /run/wrappers/bin/sudo "$0" "$@"
    fi

    echo
    echo "Google Forms Kiosk installer"
    echo "============================"
    echo
    echo "WARNING: The selected disk will be completely erased."
    echo
    ${pkgs.util-linux}/bin/lsblk -d -o NAME,SIZE,MODEL,TYPE,TRAN
    echo

    if [ "$#" -ne 1 ]; then
      echo "Usage: kiosk-install /dev/DEVICE"
      echo "Examples: /dev/mmcblk0  /dev/nvme0n1  /dev/sda"
      exit 2
    fi

    target="$1"
    if [ ! -b "$target" ]; then
      echo "ERROR: $target is not a block device."
      exit 1
    fi

    dtype="$(${pkgs.util-linux}/bin/lsblk -dn -o TYPE "$target" | ${pkgs.coreutils}/bin/tr -d '[:space:]')"
    if [ "$dtype" != "disk" ]; then
      echo "ERROR: $target is not a whole disk (TYPE=$dtype)."
      exit 1
    fi

    echo "Selected disk:"
    ${pkgs.util-linux}/bin/lsblk -o NAME,SIZE,MODEL,TYPE,FSTYPE,MOUNTPOINTS "$target"
    echo
    echo "ALL DATA ON $target WILL BE LOST."
    printf 'Type the exact device path %s to continue: ' "$target"
    read -r confirm
    if [ "$confirm" != "$target" ]; then
      echo "Confirmation did not match. Aborting."
      exit 1
    fi

    # Refuse disks containing the live ISO mount if identifiable.
    iso_src="$(${pkgs.util-linux}/bin/findmnt -n -o SOURCE /iso 2>/dev/null || true)"
    if [ -n "$iso_src" ] && [ -b "$iso_src" ]; then
      pk="$(${pkgs.util-linux}/bin/lsblk -ndo PKNAME "$iso_src" 2>/dev/null || true)"
      if [ -n "$pk" ] && [ "/dev/$pk" = "$target" ]; then
        echo "ERROR: Refusing to erase the currently booted USB device."
        exit 1
      fi
    fi

    # Unmount child partitions if anything mounted them automatically.
    while read -r part; do
      [ -z "$part" ] && continue
      ${pkgs.util-linux}/bin/umount "$part" 2>/dev/null || true
    done < <(${pkgs.util-linux}/bin/lsblk -ln -o PATH "$target" | ${pkgs.coreutils}/bin/tail -n +2)

    echo "Partitioning..."
    ${pkgs.gptfdisk}/bin/sgdisk --zap-all "$target"
    ${pkgs.gptfdisk}/bin/sgdisk -n 1:1MiB:+1GiB -t 1:EF00 -c 1:KIOSK_EFI "$target"
    ${pkgs.gptfdisk}/bin/sgdisk -n 2:0:0      -t 2:8300 -c 2:KIOSK_ROOT "$target"
    ${pkgs.parted}/bin/partprobe "$target"
    ${pkgs.coreutils}/bin/sleep 2

    case "$target" in
      /dev/mmcblk*|/dev/nvme*)
        efi="''${target}p1"
        root="''${target}p2"
        ;;
      *)
        efi="''${target}1"
        root="''${target}2"
        ;;
    esac

    if [ ! -b "$efi" ] || [ ! -b "$root" ]; then
      echo "ERROR: Expected partitions $efi and $root were not created."
      exit 1
    fi

    echo "Formatting..."
    ${pkgs.dosfstools}/bin/mkfs.fat -F 32 -n KIOSK_EFI "$efi"
    ${pkgs.e2fsprogs}/bin/mkfs.ext4 -F -L KIOSK_ROOT "$root"

    ${pkgs.coreutils}/bin/mkdir -p /mnt
    ${pkgs.util-linux}/bin/mount "$root" /mnt
    ${pkgs.coreutils}/bin/mkdir -p /mnt/boot
    ${pkgs.util-linux}/bin/mount "$efi" /mnt/boot

    echo "Installing kiosk system..."
    ${pkgs.nixos-install-tools}/bin/nixos-install \
      --root /mnt \
      --system ${installedSystem} \
      --no-root-passwd

    echo
    echo "Installation complete."
    echo "Reboot, remove the USB drive, and the tablet should boot from internal storage."
  '';
in
{
  imports = [
    "${modulesPath}/installer/cd-dvd/iso-image.nix"
    ./platform.nix
    ./admin.nix
    ./kiosk-runtime.nix
  ];

  # Keep defaults aligned with existing installed kiosks.
  system.stateVersion = "24.11";

  image.fileName = "google-form-kiosk.iso";
  isoImage = {
    volumeID = "FORM_KIOSK";
    makeEfiBootable = true;
    makeUsbBootable = true;
  };

  environment.systemPackages = with pkgs; [
    kioskInstall
    gptfdisk
    parted
    dosfstools
    e2fsprogs
    nixos-install-tools
  ];
}
