# Google Forms kiosk

A NixOS, Chromium, and Cage kiosk image for x86-64 tablets and PCs. It opens a
configured Google Form, returns to a blank form after submission, and resets
abandoned forms after the configured idle period.

## Configure

Edit [`config.json`](config.json) before building. It contains the published
Google Forms URL and reset delays, the default Wi-Fi SSID and optional
password, and Bluetooth auto-pair settings. Leave the Wi-Fi password empty for
an open network. A password included in the ISO can be extracted by anyone who
has the ISO.
- [`authorized_keys`](authorized_keys) — SSH public keys for the `admin` account. The setup script
  creates this Git-ignored file; `none` leaves SSH key access disabled and
  `current` copies a public key from `~/.ssh`. Never put a private key in the
  project.

Run `./scripts/setup.sh` to update these settings interactively. For SSH access,
enter `current`, a public key file path, or a public key line when prompted.

## Build the ISO

On Linux with Nix flakes and `just` installed, run:

    just build

`just build` copies the ISO to `kiosk-output/google-form-kiosk-<UTC timestamp>.iso`
and prints the exact path.

To write it to a USB drive, replace `/dev/sdX` with the whole device path:

    sudo dd if=kiosk-output/google-form-kiosk-YYYYMMDDTHHMMSSZ.iso of=/dev/sdX bs=4M status=progress oflag=sync

**This erases the selected drive.** Double-check the device path before running
this command.

## Hardware notes

The image targets x86-64 Linux. Cage does not include an on-screen keyboard, so
forms that require free-text entry need a physical keyboard or a separately
configured Wayland-compatible on-screen keyboard. Check touchscreen, Wi-Fi,
display orientation, brightness, and suspend behavior on the target device.

## More documentation

- [Management guides](docs/management.md) — task-focused guides for remote
  access, service controls, local login, Wi-Fi, Bluetooth, brightness, and installation.
- [Build information](docs/build-info.md) — build process and a verified local ISO record.
