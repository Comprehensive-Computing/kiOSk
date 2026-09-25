{ pkgs, ... }:

let
  kioskService = pkgs.writeShellScriptBin "kiosk-service" (pkgs.substituteAll { src = ../admin/kiosk-service.sh; systemd = "${pkgs.systemd}"; });

  kioskLogs = pkgs.writeShellScriptBin "kiosk-logs" (pkgs.substituteAll { src = ../admin/kiosk-logs.sh; systemd = "${pkgs.systemd}"; });

  kioskReboot = pkgs.writeShellScriptBin "kiosk-reboot" (pkgs.substituteAll { src = ../admin/kiosk-reboot.sh; systemd = "${pkgs.systemd}"; });


  kioskWifi = pkgs.writeShellScriptBin "kiosk-wifi" (pkgs.substituteAll { src = ../admin/kiosk-wifi.sh; networkmanager = "${pkgs.networkmanager}"; });

  kioskBrightness = pkgs.writeShellScriptBin "kiosk-brightness" (pkgs.substituteAll { src = ../admin/kiosk-brightness.sh; coreutils = "${pkgs.coreutils}"; });

  kioskBt = pkgs.writeShellScriptBin "kiosk-bt" (pkgs.substituteAll { src = ../admin/kiosk-bt.sh; bluez = "${pkgs.bluez}"; gnused = "${pkgs.gnused}"; });
  tty2AdminConsole = pkgs.writeShellScript "tty2-admin-console" (pkgs.substituteAll { src = ../admin/tty2-admin-console.sh; coreutils = "${pkgs.coreutils}"; shadow = "${pkgs.shadow}"; util-linux = "${pkgs.util-linux}"; });

in
{
  # Remote/local management account.
  # There is intentionally no default password.
  # SSH access is granted only to keys listed in ../cfg/authorized_keys.
  users.users.admin = {
    isNormalUser = true;
    description = "Kiosk Administrator";
    extraGroups = [ "wheel" "networkmanager" ];
    openssh.authorizedKeys.keyFiles = [ ../cfg/authorized_keys ];
  };

  # Key-based SSH only. No reusable/default password is exposed on the kiosk.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      X11Forwarding = false;
    };
  };

  # This is a dedicated appliance. The admin key is the authentication boundary,
  # so wheel users can use sudo without an additional kiosk-side password.
  security.sudo.wheelNeedsPassword = false;

  # Advertise the host as form-kiosk.local on the LAN.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    publish = {
      enable = true;
      addresses = true;
      workstation = true;
    };
  };

  environment.systemPackages = with pkgs; [
    openssh avahi
    kioskService kioskLogs kioskReboot
    kioskWifi kioskBrightness kioskBt
  ];

  # Dedicated tty2 service creates the local password once, then starts getty.
  # SSH password authentication remains disabled separately in OpenSSH settings.

  systemd.services."kiosk-admin-tty2" = {
    description = "Kiosk admin console on tty2";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-user-sessions.service" ];
    conflicts = [ "getty@tty2.service" ];
    serviceConfig = {
      Type = "idle";
      TTYPath = "/dev/tty2";
      StandardInput = "tty-force";
      StandardOutput = "tty";
      StandardError = "tty";
      Restart = "always";
      RestartSec = "1s";
      ExecStart = "${tty2AdminConsole}";
    };
  };

  systemd.services."getty@tty2".enable = false;

}
