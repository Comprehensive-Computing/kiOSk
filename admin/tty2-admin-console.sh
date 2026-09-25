    set -eu
    marker="/var/lib/kiosk-admin-password-set"

    create_admin_password_if_needed() {
      if [ -e "$marker" ]; then
        return
      fi

      echo "Create the LOCAL password for the 'admin' account."
      echo "SSH password login remains disabled."
      echo
      if @shadow@/bin/passwd admin; then
        @coreutils@/bin/mkdir -p /var/lib
        @coreutils@/bin/touch "$marker"
        echo
        echo "Admin password created successfully."
        echo
      else
        echo
        echo "Password setup failed or was cancelled."
        echo "It will be offered again the next time tty2 starts."
        echo
      fi
    }

    @coreutils@/bin/clear || true
    echo
    echo "=== Kiosk local administration ==="
    echo
    create_admin_password_if_needed

echo "Starting normal login on tty2..."
echo

exec @util-linux@/sbin/agetty --noclear 115200 tty2 linux
