{ pkgs, ... }:

let
  kioskStatus = pkgs.writeShellScriptBin "kiosk-status" ''
    exec ${pkgs.systemd}/bin/systemctl status google-form-kiosk
  '';

  kioskRestart = pkgs.writeShellScriptBin "kiosk-restart" ''
    exec /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl restart google-form-kiosk
  '';

  kioskStop = pkgs.writeShellScriptBin "kiosk-stop" ''
    exec /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl stop google-form-kiosk
  '';

  kioskStart = pkgs.writeShellScriptBin "kiosk-start" ''
    exec /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl start google-form-kiosk
  '';

  kioskLogs = pkgs.writeShellScriptBin "kiosk-logs" ''
    if [ "''${1:-}" = "-f" ] || [ "''${1:-}" = "--follow" ]; then
      exec ${pkgs.systemd}/bin/journalctl -fu google-form-kiosk
    else
      exec ${pkgs.systemd}/bin/journalctl -u google-form-kiosk -n 100 --no-pager
    fi
  '';

  kioskReboot = pkgs.writeShellScriptBin "kiosk-reboot" ''
    exec /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl reboot
  '';


  kioskWifiList = pkgs.writeShellScriptBin "kiosk-wifi-list" ''
    exec ${pkgs.networkmanager}/bin/nmcli device wifi list
  '';

  kioskWifiStatus = pkgs.writeShellScriptBin "kiosk-wifi-status" ''
    exec ${pkgs.networkmanager}/bin/nmcli device status
  '';

  kioskWifiConnect = pkgs.writeShellScriptBin "kiosk-wifi-connect" ''
    set -eu
    if [ "$#" -lt 2 ]; then
      echo "Usage: kiosk-wifi-connect \"SSID\" \"PASSWORD\""
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.networkmanager}/bin/nmcli device wifi connect "$1" password "$2"
  '';

  kioskWifiOpen = pkgs.writeShellScriptBin "kiosk-wifi-open" ''
    set -eu
    if [ "$#" -lt 1 ]; then
      echo "Usage: kiosk-wifi-open \"SSID\""
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.networkmanager}/bin/nmcli device wifi connect "$1"
  '';

  kioskWifiConnections = pkgs.writeShellScriptBin "kiosk-wifi-connections" ''
    exec ${pkgs.networkmanager}/bin/nmcli connection show
  '';

  kioskWifiForget = pkgs.writeShellScriptBin "kiosk-wifi-forget" ''
    set -eu
    if [ "$#" -lt 1 ]; then
      echo "Usage: kiosk-wifi-forget \"CONNECTION NAME\""
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.networkmanager}/bin/nmcli connection delete "$1"
  '';

  kioskWifiHidden = pkgs.writeShellScriptBin "kiosk-wifi-hidden" ''
    set -eu
    if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
      echo 'Usage: kiosk-wifi-hidden "SSID" [PASSWORD]' >&2
      exit 2
    fi
    args=(device wifi connect "$1")
    if [ "$#" -eq 2 ]; then
      args+=(password "$2")
    fi
    args+=(hidden yes)
    exec /run/wrappers/bin/sudo ${pkgs.networkmanager}/bin/nmcli "''${args[@]}"
  '';

  kioskBrightness = pkgs.writeShellScriptBin "kiosk-brightness" ''
    set -eu
    backlight=/sys/class/backlight/intel_backlight
    if [ ! -r "$backlight/max_brightness" ] || [ ! -r "$backlight/brightness" ]; then
      echo 'Intel backlight interface is unavailable.' >&2
      exit 1
    fi
    maximum=$(cat "$backlight/max_brightness")
    current=$(cat "$backlight/brightness")
    if [ "$maximum" -lt 1 ]; then
      echo 'Invalid maximum brightness reported by the backlight device.' >&2
      exit 1
    fi

    write_level() {
      printf '%s\n' "$1" | /run/wrappers/bin/sudo ${pkgs.coreutils}/bin/tee "$backlight/brightness" >/dev/null
      printf 'Brightness set to %s/%s (%s%%).\n' "$1" "$maximum" "$(( $1 * 100 / maximum ))"
    }

    action="''${1:-get}"
    case "$action" in
      get)
        if [ "$#" -gt 1 ]; then
          echo 'Usage: kiosk-brightness [get|max|set VALUE|percent VALUE]' >&2
          exit 2
        fi
        printf 'Brightness: %s/%s (%s%%)\n' "$current" "$maximum" "$((current * 100 / maximum))"
        ;;
      max)
        if [ "$#" -ne 1 ]; then
          echo 'Usage: kiosk-brightness max' >&2
          exit 2
        fi
        printf '%s\n' "$maximum"
        ;;
      set)
        if [ "$#" -ne 2 ] || ! [[ "$2" =~ ^[0-9]+$ ]]; then
          echo 'Usage: kiosk-brightness set VALUE' >&2
          exit 2
        fi
        level=$((10#$2))
        if [ "$level" -gt "$maximum" ]; then
          echo "Brightness must be between 0 and $maximum." >&2
          exit 2
        fi
        write_level "$level"
        ;;
      percent)
        if [ "$#" -ne 2 ] || ! [[ "$2" =~ ^[0-9]+$ ]] || [ "$2" -gt 100 ]; then
          echo 'Usage: kiosk-brightness percent 0-100' >&2
          exit 2
        fi
        percent=$((10#$2))
        write_level "$((maximum * percent / 100))"
        ;;
      *)
        if [ "$#" -eq 1 ] && [[ "$action" =~ ^[0-9]+$ ]] && [ "$action" -le 100 ]; then
          percent=$((10#$action))
          write_level "$((maximum * percent / 100))"
        else
          echo 'Usage: kiosk-brightness [get|max|set VALUE|percent VALUE]' >&2
          exit 2
        fi
        ;;
    esac
  '';

  kioskBtStatus = pkgs.writeShellScriptBin "kiosk-bt-status" ''
    set -eu
    /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl show
    /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl devices Connected
  '';

  kioskBtScan = pkgs.writeShellScriptBin "kiosk-bt-scan" ''
    set -eu
    seconds="''${1:-10}"
    if ! [[ "$seconds" =~ ^[0-9]+$ ]]; then
      echo 'Usage: kiosk-bt-scan [SECONDS]' >&2
      exit 2
    fi
    if [ "$seconds" -lt 1 ] || [ "$seconds" -gt 120 ]; then
      echo 'Scan duration must be between 1 and 120 seconds.' >&2
      exit 2
    fi
    /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl power on
    /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl --timeout "$seconds" scan on
    /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl devices
  '';

  kioskBtPaired = pkgs.writeShellScriptBin "kiosk-bt-paired" ''
    exec /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl devices Paired
  '';

  kioskBtPair = pkgs.writeShellScriptBin "kiosk-bt-pair" ''
    set -euo pipefail
    seconds="''${1:-15}"
    if ! [[ "$seconds" =~ ^[0-9]+$ ]]; then
      echo 'Usage: kiosk-bt-pair [SCAN_SECONDS]' >&2
      exit 2
    fi
    if [ "$seconds" -lt 1 ] || [ "$seconds" -gt 120 ]; then
      echo 'Scan duration must be between 1 and 120 seconds.' >&2
      exit 2
    fi

    bluetoothctl=/run/wrappers/bin/sudo
    controller=${pkgs.bluez}/bin/bluetoothctl
    "$bluetoothctl" "$controller" power on
    echo "Looking for nearby Bluetooth devices for $seconds seconds..."
    "$bluetoothctl" "$controller" --timeout "$seconds" scan on

    mapfile -t devices < <("$bluetoothctl" "$controller" devices | \
      ${pkgs.gnused}/bin/sed -nE 's/^Device ([[:xdigit:]:]{17}) (.*)$/\1|\2/p')
    if [ ''${#devices[@]} -eq 0 ]; then
      echo 'No Bluetooth devices found. Put the keyboard in pairing mode and try again.' >&2
      exit 1
    fi

    echo
    echo 'Nearby devices:'
    for index in "''${!devices[@]}"; do
      entry="''${devices[$index]}"
      printf '  %d) %s\n' "$((index + 1))" "''${entry#*|}"
    done
    echo
    read -r -p 'Enter the keyboard number to pair: ' choice
    if ! [[ "$choice" =~ ^[0-9]+$ ]]; then
      echo 'Enter one of the listed numbers.' >&2
      exit 2
    fi
    if [ "$choice" -lt 1 ] || [ "$choice" -gt ''${#devices[@]} ]; then
      echo 'That number is not in the list.' >&2
      exit 2
    fi

    entry="''${devices[$((choice - 1))]}"
    address="''${entry%%|*}"
    name="''${entry#*|}"
    echo "Pairing with $name ($address). Follow any passkey prompt."

    init_file="$(mktemp)"
    trap 'rm -f "$init_file"' EXIT
    {
      echo 'power on'
      echo 'agent KeyboardDisplay'
      echo 'default-agent'
      echo "pair $address"
      echo "trust $address"
      echo "connect $address"
    } > "$init_file"
    "$bluetoothctl" "$controller" --agent KeyboardDisplay --init-script "$init_file"
  '';

  kioskBtConnect = pkgs.writeShellScriptBin "kiosk-bt-connect" ''
    set -eu
    if [ "$#" -ne 1 ]; then
      echo 'Usage: kiosk-bt-connect XX:XX:XX:XX:XX:XX' >&2
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl connect "$1"
  '';

  kioskBtDisconnect = pkgs.writeShellScriptBin "kiosk-bt-disconnect" ''
    set -eu
    if [ "$#" -ne 1 ]; then
      echo 'Usage: kiosk-bt-disconnect XX:XX:XX:XX:XX:XX' >&2
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl disconnect "$1"
  '';

  kioskBtForget = pkgs.writeShellScriptBin "kiosk-bt-forget" ''
    set -eu
    if [ "$#" -ne 1 ]; then
      echo 'Usage: kiosk-bt-forget XX:XX:XX:XX:XX:XX' >&2
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl remove "$1"
  '';

  kioskBtPower = pkgs.writeShellScriptBin "kiosk-bt-power" ''
    set -eu
    if [ "$#" -ne 1 ] || { [ "$1" != on ] && [ "$1" != off ]; }; then
      echo 'Usage: kiosk-bt-power on|off' >&2
      exit 2
    fi
    exec /run/wrappers/bin/sudo ${pkgs.bluez}/bin/bluetoothctl power "$1"
  '';
  tty2AdminConsole = pkgs.writeShellScript "tty2-admin-console" ''
    set -eu
    marker="/var/lib/kiosk-admin-password-set"

    ${pkgs.coreutils}/bin/clear || true
    echo
    echo "=== Kiosk local administration ==="
    echo

    if [ ! -e "$marker" ]; then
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
    fi

    echo "Starting normal login on tty2..."
    echo

    exec ${pkgs.util-linux}/sbin/agetty --noclear 115200 tty2 linux
  '';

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
    kioskStatus kioskRestart kioskStop kioskStart kioskLogs kioskReboot
    kioskWifiList kioskWifiStatus kioskWifiConnect kioskWifiOpen
    kioskWifiConnections kioskWifiForget kioskWifiHidden kioskBrightness
    kioskBtStatus kioskBtScan kioskBtPaired kioskBtPair
    kioskBtConnect kioskBtDisconnect kioskBtForget kioskBtPower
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
