# Kiosk service and logs

Run these commands from an [SSH session](ssh-access.md) or the
[local admin console](local-console.md).

| Task | Command |
| --- | --- |
| Show status | `kiosk-service status` |
| Restart the Chromium kiosk session | `kiosk-service restart` |
| Stop the kiosk session | `kiosk-service stop` |
| Start the kiosk session | `kiosk-service start` |
| Show the latest 100 log lines | `kiosk-logs` |
| Follow logs live | `kiosk-logs -f` |
| Reboot the tablet | `kiosk-reboot` |

The `admin` account is a wheel user, so ordinary NixOS and systemd commands
also work:

    sudo systemctl restart google-form-kiosk
    sudo reboot
    journalctl -u google-form-kiosk
