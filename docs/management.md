# Kiosk management

See the [README](../README.md) for configuration and build instructions.

## Before building: add your SSH key

Run the setup script to configure SSH access interactively:

    ./scripts/setup.sh

At the SSH key prompt, enter `current` to copy a public key from `~/.ssh`,
provide a public key file path or key line, or press Enter to use `none`.
`current` checks `id_ed25519.pub`, `id_ecdsa.pub`, then `id_rsa.pub`.

To create a key if you do not already have one:

    ssh-keygen -t ed25519

Your public key is normally:

    ~/.ssh/id_ed25519.pub

Copy the single public-key line into:

    authorized_keys

You can also configure the file manually. If it does not exist yet, create it
from the example first:

    cp authorized_keys.example authorized_keys

Remove the placeholder comments if desired.

Do NOT put the private key into the kiosk project.

## Connect remotely

The kiosk advertises itself over mDNS as:

    form-kiosk.local

Connect with:

    ssh admin@form-kiosk.local

If your network does not support mDNS, find the kiosk's IP address and use:

    ssh admin@IP_ADDRESS

Password SSH login and direct root SSH login are disabled.

## Management commands

Status:

    kiosk-service status

Restart Chromium/kiosk session:

    kiosk-service restart

Stop the kiosk session:

    kiosk-service stop

Start it again:

    kiosk-service start

Show the latest 100 kiosk log lines:

    kiosk-logs

Follow kiosk logs live:

    kiosk-logs -f

Reboot the tablet:

    kiosk-reboot

## Normal system commands

Because `admin` is a wheel user, you can also use ordinary NixOS/systemd commands:

    sudo systemctl restart google-form-kiosk
    sudo reboot
    journalctl -u google-form-kiosk

The dedicated kiosk user is not an administrator.

## Security model

- SSH accepts public keys only.
- Password SSH authentication is disabled.
- Root SSH login is disabled.
- The admin account has passwordless sudo because the SSH private key is the authentication boundary for this single-purpose appliance.
- Keep the private SSH key only on trusted management machines.

If the private key is ever lost or exposed, rebuild/update the kiosk with a new public key.


## Local first-boot admin password setup

The kiosk display remains on tty1.

To configure the local admin password, attach a keyboard and press:

    Ctrl+Alt+F2

On first boot, tty2 automatically opens the `admin` console and immediately asks you to set a local password.

That password is for physical/local console login only. SSH password authentication remains disabled.

After the password has been set once, the system records:

    /var/lib/kiosk-admin-password-set

You can then use the local admin console for Wi-Fi changes and troubleshooting.

## Default Wi-Fi

The image automatically attempts to connect to the SSID configured in
`config.json` under `wifi`. Leave its password empty for an open network. If a password is
configured, it is included in the image and can be extracted by anyone who has
the image.

To add another secured network later:

    nmcli device wifi list
    sudo nmcli device wifi connect "Your WiFi Name" password "YourPassword"

For another open network:

    sudo nmcli device wifi connect "SSID"

NetworkManager stores the connection and enables autoconnect.

To return to the kiosk screen:

    Ctrl+Alt+F1


## Wi-Fi commands

List nearby Wi-Fi networks:

    kiosk-wifi list

Show Wi-Fi/network device status:

    kiosk-wifi status

Connect to a password-protected Wi-Fi network:

    kiosk-wifi connect "Network Name" "Password"

Connect to an open Wi-Fi network:

    kiosk-wifi open "Network Name"

Show saved NetworkManager connections:

    kiosk-wifi connections

Forget a saved Wi-Fi connection:

    kiosk-wifi forget "Connection Name"

Add and connect to a hidden open network:

    kiosk-wifi hidden "Hidden Network Name"

Add and connect to a hidden WPA/WPA2-Personal network:

    kiosk-wifi hidden "Hidden Network Name" "Password"

NetworkManager saves the hidden-network profile for automatic reconnection.
Enterprise networks need a separately configured profile.

Examples:

    kiosk-wifi open "Bennington Museum"

    kiosk-wifi connect "My Hotspot" "example-password"

These commands are wrappers around NetworkManager's `nmcli` tool.


## Screen brightness

Show the current raw brightness, maximum raw brightness, and percentage:

    kiosk-brightness
    kiosk-brightness get

Get just the device's maximum raw brightness value:

    kiosk-brightness max

Set a raw brightness value from 0 to the reported maximum:

    kiosk-brightness set VALUE

Or set a percentage from 0 to 100 (a number alone is also treated as a
percentage):

    kiosk-brightness percent 50
    kiosk-brightness 50

This uses the tablet's `/sys/class/backlight/intel_backlight` interface.


## Bluetooth keyboard

Bluetooth is enabled at boot. To pair a keyboard, put the keyboard in pairing
mode, then scan for nearby devices:

    kiosk-bt status
    kiosk-bt scan 15
    kiosk-bt paired

Pair from a numbered list of nearby devices (put the keyboard in pairing mode
first). The optional argument sets how long to scan, in seconds:

    kiosk-bt pair 15

Choose the keyboard by its displayed number. The helper pairs, trusts, and
connects it; follow any passkey prompt on the tablet or keyboard.

Other Bluetooth shortcuts:

    kiosk-bt status
    kiosk-bt scan [SECONDS]
    kiosk-bt paired
    kiosk-bt pair [SCAN_SECONDS]
    kiosk-bt connect XX:XX:XX:XX:XX:XX
    kiosk-bt disconnect XX:XX:XX:XX:XX:XX
    kiosk-bt forget XX:XX:XX:XX:XX:XX
    kiosk-bt power on|off

The `bluetooth-autopair` service watches for devices listed in
`config.json` under `bluetooth.autoPair`. For each configured address and advertised name, it
attempts pairing and trust when the device is detected, then retries connection
periodically after it is bonded. Set `autoPair.enabled` to `false` to disable
the service. If automatic pairing does not complete, use `kiosk-bt pair` for
interactive pairing.

Pairing state is saved on the system where pairing occurs. The live USB's
pairing state is not copied by `kiosk-install`; after installing, put configured
devices back into pairing mode so the installed system can pair with them.
Pairing performed on internal storage persists across reboots.


## Persistent installation

Boot the USB image first. Attach a keyboard and switch to the admin console:

    Ctrl+Alt+F2

List the available whole disks:

    lsblk -d -o NAME,SIZE,MODEL,TYPE,TRAN

Identify the tablet's INTERNAL storage carefully, then run:

    kiosk-install /dev/DEVICE

Examples of internal-storage names include `/dev/mmcblk0`, `/dev/nvme0n1`, or `/dev/sda`.

**Warning:** `kiosk-install` completely erases the selected disk. It displays the disk and requires you to type the exact device path again before it proceeds.

The installer creates a 1 GiB UEFI system partition and uses the rest of the disk for an ext4 root filesystem, then installs the same managed kiosk system and systemd-boot.

After installation completes:

    reboot

Remove the USB drive while rebooting. The tablet should then boot the kiosk from internal storage. Local admin password changes, Wi-Fi connections, logs, and other state will then persist normally.

After the local admin password has been set once, `Ctrl+Alt+F2` will require that password instead of automatically logging into the admin account.

## Virtual terminal switching

Cage is launched with `-s`, which allows Linux virtual-terminal switching.

Use:

    Ctrl+Alt+F2

to open the local admin console, and:

    Ctrl+Alt+F1

to return to the kiosk.

On compact keyboards, you may also need to hold `Fn`.

## First local admin login

On a fresh installation or live boot where the admin password has not been set yet:

    Ctrl+Alt+F2

tty2 automatically logs in as `admin` once and immediately runs `passwd admin`. Choose the local admin password there.

After `passwd` succeeds, the system creates:

    /var/lib/kiosk-admin-password-set

From that point on, future tty2 sessions use a normal `admin` login prompt and require the password you chose.

SSH password authentication remains disabled; SSH continues to use the configured public key only.

Return to the kiosk with:

    Ctrl+Alt+F1

## Corrected tty2 password setup

On the first `Ctrl+Alt+F2`, tty2 now directly asks you to create the local `admin` password.

After you enter it twice successfully, a normal `login:` prompt appears. Log in as `admin` with the password you just created.

Future visits to tty2 go directly to the normal login prompt.

SSH password authentication remains disabled.
