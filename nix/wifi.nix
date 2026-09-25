{ ... }:

let
  config = builtins.fromJSON (builtins.readFile ../config.json);
  wifi = config.wifi;
  wifiSecurity = if wifi.password == "" then "" else ''
      key-mgmt=wpa-psk
      psk=${wifi.password}
  '';
in
{
  environment.etc."NetworkManager/system-connections/Kiosk default Wi-Fi.nmconnection" = {
    mode = "0600";
    text = ''
      [connection]
      id=${wifi.ssid}
      type=wifi
      autoconnect=true
      autoconnect-priority=100

      [wifi]
      mode=infrastructure
      ssid=${wifi.ssid}

      [wifi-security]
      ${wifiSecurity}

      [ipv4]
      method=auto

      [ipv6]
      method=auto
    '';
  };
}
