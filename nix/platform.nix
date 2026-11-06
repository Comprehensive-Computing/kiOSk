{ lib, pkgs, ... }:

let
  config = builtins.fromJSON (builtins.readFile ../config.json);
  bluetooth = config.bluetooth;
  autoPair = bluetooth.autoPair;
  deviceAddresses = lib.concatMapStringsSep " "
    (device: lib.escapeShellArg device.address)
    autoPair.devices;
  deviceNames = lib.concatMapStringsSep " "
    (device: lib.escapeShellArg device.name)
    autoPair.devices;
  bluetoothAutoPair = pkgs.writeShellScript "bluetooth-autopair" ''
    set -u
    bluetoothctl=${pkgs.bluez}/bin/bluetoothctl
    grep=${pkgs.gnugrep}/bin/grep
    addresses=( ${deviceAddresses} )
    names=( ${deviceNames} )

    while true; do
      echo "Scanning for configured Bluetooth devices."
      scan_output=$("$bluetoothctl" --timeout 15 scan on 2>&1 || true)
      available=$("$bluetoothctl" devices 2>/dev/null || true)
      paired=$("$bluetoothctl" devices Paired 2>/dev/null || true)
      connected=$("$bluetoothctl" devices Connected 2>/dev/null || true)

      for index in "''${!addresses[@]}"; do
        address="''${addresses[$index]}"
        name="''${names[$index]}"
        device_line=$(printf '%s\n' "$available" | "$grep" -Fi "$address" || true)

        if printf '%s\n' "$paired" | "$grep" -Fqi "$address"; then
          if ! printf '%s\n' "$connected" | "$grep" -Fqi "$address" &&
             printf '%s\n' "$scan_output" | "$grep" -Fqi "$address"; then
            echo "Reconnecting to $name ($address)."
            "$bluetoothctl" connect "$address" || true
          fi
        elif printf '%s\n' "$scan_output" | "$grep" -Fqi "$address" &&
             printf '%s\n' "$device_line" | "$grep" -Fiq "$name"; then
          echo "Pairing with $name ($address)."
          if "$bluetoothctl" --agent NoInputNoOutput pair "$address"; then
            "$bluetoothctl" trust "$address" || true
            "$bluetoothctl" connect "$address" || true
          else
            echo "Automatic pairing failed for $name ($address). Use kiosk-bt pair for interactive pairing."
          fi
        fi
      done

      ${pkgs.coreutils}/bin/sleep 10
    done
  '';

in
{
  imports = [ ./wifi.nix ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "nvme"
    "squashfs"
    # The tablet's internal storage is eMMC (mmcblk0), so these must be
    # available in the initrd before the root filesystem label can be found.
    "sdhci_pci"
    "sdhci"
    "cqhci"
    "mmc_block"
    "mmc_core"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];

  boot.initrd.kernelModules = [
    "sdhci_pci"
    "mmc_block"
    "squashfs"
  ];

  hardware.graphics.enable = true;
  hardware.enableRedistributableFirmware = true;
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  systemd.services.bluetooth-autopair = lib.mkIf autoPair.enabled {
    description = "Pair and reconnect configured Bluetooth devices";
    wantedBy = [ "multi-user.target" ];
    after = [ "bluetooth.service" ];
    requires = [ "bluetooth.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${bluetoothAutoPair}";
      Restart = "always";
      RestartSec = "5s";
    };
  };

  networking.hostName = "form-kiosk";
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 22 ];

  time.timeZone = "America/New_York";
  services.seatd.enable = true;

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    IdleAction = "ignore";
    HandlePowerKey = "poweroff";
  };
  boot.kernelParams = [
    "quiet"
    "loglevel=3"
    "udev.log_level=3"
  ];

  boot.consoleLogLevel = 0;

  environment.systemPackages = with pkgs; [ networkmanager bluez ];
}
