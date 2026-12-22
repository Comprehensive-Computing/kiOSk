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

## Browser tabs or address bar visible

The launcher uses Chromium app mode to remove tabs and the address bar, with
kiosk mode for fullscreen display. The extension handles form resets and
Google Forms footer controls inside the page.

After deploying an updated image, restart with `kiosk-service restart` and
check that the form fills the screen without browser controls. Tapping a text
field should still allow typing, and submitting a response should return to a
blank form after the configured delay.

If browser controls remain visible, collect the running command and kiosk logs:

    ps -eo pid,user,args | grep '[c]hromium'
    kiosk-logs

The main Chromium process should include `--kiosk` and `--app=` with the form
URL. A browser opened separately from the kiosk service can use a different
window mode.
