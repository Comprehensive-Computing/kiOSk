{ lib, pkgs, ... }:

let
  config = builtins.fromJSON (builtins.readFile ../config.json);
  homepageConfig = config.homepage;
  homepage = homepageConfig.url;
  resetSettings = {
    submitResetDelayMs = homepageConfig.submitResetDelayMs;
    idleResetMs = homepageConfig.idleResetMs;
  };
  resetSettingsScript = pkgs.writeText "google-forms-kiosk-settings.js"
    "globalThis.KIOSK_RESET_SETTINGS = ${builtins.toJSON resetSettings};\n";

  formResetExtension = pkgs.runCommand "google-forms-kiosk-extension" {} ''
    mkdir -p $out
    cp ${../extension/manifest.json} $out/manifest.json
    cp ${../extension/content.js} $out/content.js
    cp ${resetSettingsScript} $out/settings.js
  '';

  setNativeZoomPreference = pkgs.writeText "set-kiosk-native-zoom.pl" ''
    use strict;
    use warnings;
    use JSON::PP qw(decode_json encode_json);

    my $path = shift or die "Preferences path required\n";
    my $prefs = {};

    if (-s $path) {
      open my $input, "<", $path or die "Cannot read $path: $!\n";
      local $/;
      $prefs = decode_json(<$input>);
      close $input or die "Cannot close $path: $!\n";
    }

    die "Unexpected Chromium preferences format\n" unless ref($prefs) eq "HASH";
    $prefs->{partition} ||= {};
    $prefs->{partition}{per_host_zoom_levels} ||= {};
    $prefs->{partition}{per_host_zoom_levels}{x} ||= {};
    $prefs->{partition}{per_host_zoom_levels}{x}{"docs.google.com"} = {
      last_modified => "" . int((time() + 11644473600) * 1000000),
      zoom_level => log(1.8) / log(1.2),
    };

    my $temporary = "$path.tmp.$$";
    open my $output, ">", $temporary or die "Cannot write $temporary: $!\n";
    chmod 0600, $temporary or die "Cannot chmod $temporary: $!\n";
    print {$output} encode_json($prefs) or die "Cannot write $temporary: $!\n";
    close $output or die "Cannot close $temporary: $!\n";
    rename $temporary, $path or die "Cannot replace $path: $!\n";
  '';

  kioskLauncher = pkgs.writeShellScriptBin "google-form-kiosk" ''
    set -eu

    profile=/home/kiosk/.config/chromium-kiosk/Default
    mkdir -p "$profile"
    ${pkgs.perl}/bin/perl ${setNativeZoomPreference} "$profile/Preferences"

    # App mode removes browser tabs and the address bar independently of the
    # compositor's fullscreen handling. Kiosk mode keeps the app fullscreen.
    exec ${pkgs.chromium}/bin/chromium \
      --ozone-platform=wayland \
      --enable-features=UseOzonePlatform \
      --kiosk \
      --no-first-run \
      --disable-session-crashed-bubble \
      --disable-translate \
      --disable-sync \
      --password-store=basic \
      --user-data-dir=/home/kiosk/.config/chromium-kiosk \
      --load-extension=${formResetExtension} \
      ${lib.escapeShellArg "--app=${homepage}"}
  '';

in
{
  users.users.kiosk = {
    isNormalUser = true;
    uid = 1000;
    description = "Kiosk";
    extraGroups = [ "video" "input" "networkmanager" ];
    createHome = true;
  };

  environment.systemPackages = [ pkgs.chromium pkgs.cage kioskLauncher ];

  systemd.services.google-form-kiosk = {
    description = "Google Forms Chromium kiosk";
    wantedBy = [ "multi-user.target" ];
    after = [
      "systemd-user-sessions.service"
      "network-online.target"
      "systemd-logind.service"
    ];
    wants = [ "network-online.target" ];

    environment = {
      XDG_RUNTIME_DIR = "/run/user/1000";
      XDG_SESSION_TYPE = "wayland";
      XDG_SEAT = "seat0";
      XDG_VTNR = "1";
      # Bind device access to the PAM session on tty1. seatd instead chooses
      # the active VT when Cage connects, which can capture the admin console
      # if the kiosk restarts while tty2 is active.
      LIBSEAT_BACKEND = "logind";
      MOZ_ENABLE_WAYLAND = "1";
    };

    serviceConfig = {
      User = "kiosk";
      PAMName = "login";
      TTYPath = "/dev/tty1";
      StandardInput = "tty-force";
      StandardOutput = "journal";
      StandardError = "journal";
      Restart = "always";
      RestartSec = "2s";
      ExecStart = "${pkgs.cage}/bin/cage -d -s -- ${kioskLauncher}/bin/google-form-kiosk";
    };
  };

  systemd.tmpfiles.rules = [
    "d /run/user/1000 0700 kiosk kiosk -"
  ];

  systemd.services."getty@tty1".enable = false;
}
