# SSH access

## Add an admin key before building

Run `./scripts/setup.sh` from the project root. At the SSH key prompt, enter
`current` to copy a public key from `~/.ssh`, provide a public key file path or
key line, or press Enter to use `none`. `current` checks `id_ed25519.pub`,
`id_ecdsa.pub`, then `id_rsa.pub`.

To create a key if needed:

    ssh-keygen -t ed25519

The public key is normally `~/.ssh/id_ed25519.pub`. To configure it manually,
copy its single public-key line into `authorized_keys`. If that file does not
exist, create it from the example first:

    cp authorized_keys.example authorized_keys

You can remove the placeholder comments. Never put the private key in the
kiosk project.

## Connect remotely

The kiosk advertises itself over mDNS as `form-kiosk.local`:

    ssh admin@form-kiosk.local

If mDNS is unavailable, find the kiosk's IP address and use:

    ssh admin@IP_ADDRESS

SSH accepts public keys only. Password SSH login and direct root SSH login are
disabled. The `admin` account has passwordless sudo because its SSH private
key is the authentication boundary for this single-purpose appliance. Keep
that key only on trusted management machines. The dedicated kiosk user is not
an administrator.

If the private key is lost or exposed, rebuild or update the kiosk with a new
public key. The [local admin password](local-console.md) does not enable SSH
password login.
