# Kiosk ISO build

See the [README](../README.md) for current configuration and build instructions.

- Source: `google-form-kiosk-iso-source-installable-tty2-password-fixed.zip`, with the latest workspace changes
- Output: `kiosk-output/google-form-kiosk-live-initrd-squashfs-fixed.iso`
- Size: 1,801,322,496 bytes
- SHA-256: `a4d9553336dfc5ab99ccd5becdf4f3039c88559118a710467d1237b5b860fd8a`
- Format: bootable ISO 9660, volume ID `FORM_KIOSK`
- nixpkgs lock: `50ab793786d9de88ee30ec4e4c24fb4236fc2674` (`nixos-24.11`)
- VM test: not performed

The live initrd explicitly loads `squashfs`, along with the loop and eMMC modules, to support mounting the live system store and booting on the tablet's eMMC storage. The saved ISO was compared byte-for-byte with the built Nix store artifact.
