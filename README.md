# Google Forms kiosk

A NixOS, Chromium, and Cage kiosk image for x86-64 tablets and PCs. It opens a
configured Google Form, returns to a blank form after submission, and resets
abandoned forms after the configured idle period.

## Configure

Edit the values in `cfg/` before building:

- [`homepage.json`](cfg/homepage.json) — published Google Forms URL and
  submission/idle reset delays in milliseconds.
- [`wifi.json`](cfg/wifi.json) — default Wi-Fi SSID and optional password.
  Leave the password empty for an open network. A password included in the ISO
  can be extracted by anyone who has the ISO.
- [`bluetooth.json`](cfg/bluetooth.json) — enable or disable automatic pairing
  and list devices by advertised name and address.
- `authorized_keys` — SSH public key for the `admin` account. Copy
  `cfg/authorized_keys.example` to `cfg/authorized_keys`, then replace the
  comment with your public key. The local file is Git-ignored; never put a
  private key in the project.

## Build the ISO

On Linux with Nix flakes enabled, run:

    ./build.sh

The ISO is available at `result/iso/google-form-kiosk.iso`.

To write it to a USB drive, replace `/dev/sdX` with the whole device path:

    sudo dd if=result/iso/google-form-kiosk.iso of=/dev/sdX bs=4M status=progress oflag=sync

**This erases the selected drive.** Double-check the device path before running
this command.

## Hardware notes

The image targets x86-64 Linux. Cage does not include an on-screen keyboard, so
forms that require free-text entry need a physical keyboard or a separately
configured Wayland-compatible on-screen keyboard. Check touchscreen, Wi-Fi,
display orientation, brightness, and suspend behavior on the target device.

## More documentation

- [Management guide](docs/management.md) — remote access, Wi-Fi, Bluetooth,
  brightness, and installing to internal storage.
- [Build information](docs/build-info.md) — details about a recorded ISO build.
