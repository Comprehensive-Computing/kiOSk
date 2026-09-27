show_logs() {
    if [ "${1:-}" = "-f" ] || [ "${1:-}" = "--follow" ]; then
        exec @systemd@/bin/journalctl -fu google-form-kiosk
    fi
    exec @systemd@/bin/journalctl -u google-form-kiosk -n 100 --no-pager
}

show_logs "$@"
