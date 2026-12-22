# Local admin console

The kiosk display runs on tty1. Attach a keyboard and press `Ctrl+Alt+F2` to
open the admin console on tty2. On compact keyboards, you may also need to
hold `Fn`.

On a fresh live boot or installation, tty2 first asks you to create a local
password for `admin`. After you enter it twice successfully, a normal `login:`
prompt appears. Log in as `admin` with the password you just created.

The system then records `/var/lib/kiosk-admin-password-set`. Future visits to
tty2 show the normal login prompt and require that password. If password setup
fails or is cancelled, tty2 offers it again when it next starts.

The password is for physical console login only; SSH password authentication
remains disabled. Use the console for Wi-Fi changes and troubleshooting.

Press `Ctrl+Alt+F1` to return to the kiosk screen. Cage allows this virtual
terminal switching.

The kiosk uses logind with a PAM session bound to tty1. Switching to tty2
should suspend its display and input access until you return to tty1.

After deploying changes to the kiosk service, check this on the tablet:

1. Switch to tty2 and keep the console open longer than the form's idle reset
   interval. The kiosk should stay on tty1.
2. From SSH, run `kiosk-service restart` while tty2 is active. The console
   should remain usable; return to tty1 to check the kiosk resumes.

If the display is taken over again, collect:

    loginctl list-sessions
    sudo systemctl show google-form-kiosk -p NRestarts -p Environment -p TTYPath
    kiosk-logs
