{ pkgs, ... }:

let
  makeAdminCommand = name: source: substitutions:
    let
      script = pkgs.substituteAll ({ src = source; } // substitutions);
    in
    pkgs.writeShellScriptBin name ''
      exec ${pkgs.bash}/bin/bash ${script} "$@"
    '';

  kioskService = makeAdminCommand "kiosk-service" ../admin/kiosk-service.sh {
    systemd = "${pkgs.systemd}";
  };

  kioskLogs = makeAdminCommand "kiosk-logs" ../admin/kiosk-logs.sh {
    systemd = "${pkgs.systemd}";
  };

  kioskReboot = makeAdminCommand "kiosk-reboot" ../admin/kiosk-reboot.sh {
    systemd = "${pkgs.systemd}";
  };

  kioskWifi = makeAdminCommand "kiosk-wifi" ../admin/kiosk-wifi.sh {
    networkmanager = "${pkgs.networkmanager}";
  };

  kioskBrightness = makeAdminCommand "kiosk-brightness" ../admin/kiosk-brightness.sh {
    coreutils = "${pkgs.coreutils}";
  };

  kioskBt = makeAdminCommand "kiosk-bt" ../admin/kiosk-bt.sh {
    bluez = "${pkgs.bluez}";
    gnused = "${pkgs.gnused}";
  };
  tty2AdminConsole = pkgs.writeShellScript "tty2-admin-console" ''
    set -eu
    marker="/var/lib/kiosk-admin-password-set"

    create_admin_password_if_needed() {
      if [ -e "$marker" ]; then
        return
      fi

      echo "Create the LOCAL password for the 'admin' account."
      echo "SSH password login remains disabled."
      echo
      if ${pkgs.shadow}/bin/passwd admin; then
        ${pkgs.coreutils}/bin/mkdir -p /var/lib
        ${pkgs.coreutils}/bin/touch "$marker"
        echo
        echo "Admin password created successfully."
        echo
      else
        echo
        echo "Password setup failed or was cancelled."
        echo "It will be offered again the next time tty2 starts."
        echo
      fi
    }

    ${pkgs.coreutils}/bin/clear || true
    echo
    echo "=== Kiosk local administration ==="
    echo
    create_admin_password_if_needed

    echo "Starting normal login on tty2..."
    echo

    exec ${pkgs.util-linux}/sbin/agetty --login-program ${pkgs.shadow}/bin/login --noclear 115200 tty2 linux
  '';

in
{
  # Remote/local management account.
  # There is intentionally no default password.
  # SSH access is granted only to keys listed in ../authorized_keys.
  users.users.admin = {
    isNormalUser = true;
    description = "Kiosk Administrator";
    extraGroups = [ "wheel" "networkmanager" ];
    openssh.authorizedKeys.keyFiles = [ ../authorized_keys ];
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
