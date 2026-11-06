# Kiosk ISO build information

## Current build process

The [README](../README.md) covers configuration and writing the ISO to a USB
drive. On Linux with Nix flakes and `just`, run `just build` from the project
root. The recipe builds the `iso` flake output and copies the single ISO in
`result/iso/` to
`kiosk-output/google-form-kiosk-<UTC timestamp>.iso`. It prints the copied
file's exact path.

The flake targets `x86_64-linux` and pins nixpkgs to the `nixos-26.05` branch
at revision `c56a87d8e41ce69bd2af57eb35dcc117a9dfca33` in `flake.lock`.
NixOS generates the build's ISO filename, which can include its version and
architecture. The recipe checks that exactly one ISO is present before copying
it. The ISO configuration sets its volume ID to `FORM_KIOSK`.

Both configurations retain `system.stateVersion = "24.11"` to preserve state
compatibility for existing installations. This setting is independent of the
NixOS release used to build the system.

## Local ISO record

The following file was present and checked on 2026-09-25. It predates the
NixOS 26.05 upgrade and is a historical artifact; rebuild with `just build`
to produce an upgraded ISO.

| Property | Value |
| --- | --- |
| File | `kiosk-output/google-form-kiosk-20260925T213107Z.iso` |
| Size | 1,801,322,496 bytes |
| SHA-256 | `1bc85a5e686a306355f7c7eafc9ab78aa43961e47ca751900e0d668b057dff12` |
| Format | Bootable ISO 9660, volume ID `FORM_KIOSK` |

This file matched `result/iso/google-form-kiosk.iso` byte for byte at the time
of the check. The ISO does not identify the exact source revision used to build
it. Run `just build` again to include subsequent workspace changes, then
record the new output path and checksum.

To verify the recorded file locally:

    sha256sum kiosk-output/google-form-kiosk-20260925T213107Z.iso
