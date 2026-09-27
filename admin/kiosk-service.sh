set -eu

command="${1:-help}"
if [ "$#" -gt 0 ]; then shift; fi

print_help() {
    cat <<'HELP'
Usage: kiosk-service COMMAND

Commands:
  status                       Show kiosk service status
  start                        Start the kiosk service
  stop                         Stop the kiosk service
  restart                      Restart the kiosk service
  help                         Show this help
HELP
}

if [ "$#" -ne 0 ]; then
    echo 'Usage: kiosk-service {status|start|stop|restart|help}' >&2
    exit 2
fi

case "$command" in
help)
    print_help
    ;;
status)
    exec @systemd@/bin/systemctl status google-form-kiosk
    ;;
start | stop | restart)
    exec /run/wrappers/bin/sudo @systemd@/bin/systemctl "$command" google-form-kiosk
    ;;
*)
    echo 'Usage: kiosk-service {status|start|stop|restart|help}' >&2
    exit 2
    ;;
esac
