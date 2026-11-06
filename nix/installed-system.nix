{ ... }:

{
  imports = [
    ./platform.nix
    ./admin.nix
    ./kiosk-runtime.nix
  ];

  # Preserve state compatibility when upgrading the NixOS release.
  system.stateVersion = "24.11";

  fileSystems."/" = {
    device = "/dev/disk/by-label/KIOSK_ROOT";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/KIOSK_EFI";
    fsType = "vfat";
    options = [ "fmask=0022" "dmask=0022" ];
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
}
