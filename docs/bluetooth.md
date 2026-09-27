# Bluetooth keyboards

Bluetooth is enabled at boot. Put the keyboard in pairing mode, then inspect
nearby and paired devices:

    kiosk-bt status
    kiosk-bt scan 15
    kiosk-bt paired

To pair interactively, put the keyboard in pairing mode and run:

    kiosk-bt pair 15

The optional argument is the scan duration in seconds. Choose the keyboard
from the numbered list. The helper pairs, trusts, and connects it; follow any
passkey prompt on the tablet or keyboard.

Other shortcuts:

    kiosk-bt scan [SECONDS]
    kiosk-bt paired
    kiosk-bt connect XX:XX:XX:XX:XX:XX
    kiosk-bt disconnect XX:XX:XX:XX:XX:XX
    kiosk-bt forget XX:XX:XX:XX:XX:XX
    kiosk-bt power on|off

## Automatic pairing

The `bluetooth-autopair` service watches for the addresses and advertised names
listed under `bluetooth.autoPair` in `config.json`. It attempts to pair and
trust detected devices, then retries connections after they are bonded. Set
`autoPair.enabled` to `false` to disable the service. If automatic pairing
fails, use `kiosk-bt pair` for interactive pairing.

Pairing state stays on the system where pairing occurs. `kiosk-install` does
not copy pairing state from the live USB. After [installation](installation.md),
put configured devices back into pairing mode so the installed system can pair
with them. Pairing on internal storage persists across reboots.
