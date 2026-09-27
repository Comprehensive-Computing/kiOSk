set -eu

command="${1:-help}"
if [ "$#" -gt 0 ]; then shift; fi

print_help() {
    cat <<'HELP'
Usage: kiosk-wifi COMMAND [ARGS...]

Commands:
  list                         List nearby Wi-Fi networks
  status                       Show network device status
  connect SSID PASSWORD        Connect to a protected network
  open SSID                    Connect to an open network
  connections                  List saved connections
  forget CONNECTION            Delete a saved connection
  hidden SSID [PASSWORD]       Connect to a hidden network
  help                         Show this help
HELP
}

connect_network() {
    if [ "$#" -lt 2 ]; then
        echo 'Usage: kiosk-wifi connect "SSID" "PASSWORD"' >&2
        exit 2
    fi
    exec /run/wrappers/bin/sudo @networkmanager@/bin/nmcli device wifi connect "$1" password "$2"
}

connect_open_network() {
    if [ "$#" -lt 1 ]; then
        echo 'Usage: kiosk-wifi open "SSID"' >&2
        exit 2
    fi
    exec /run/wrappers/bin/sudo @networkmanager@/bin/nmcli device wifi connect "$1"
}

forget_connection() {
    if [ "$#" -lt 1 ]; then
        echo 'Usage: kiosk-wifi forget "CONNECTION NAME"' >&2
        exit 2
    fi
    exec /run/wrappers/bin/sudo @networkmanager@/bin/nmcli connection delete "$1"
}

connect_hidden_network() {
    if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
        echo 'Usage: kiosk-wifi hidden "SSID" [PASSWORD]' >&2
        exit 2
    fi
    args=(device wifi connect "$1")
    if [ "$#" -eq 2 ]; then args+=(password "$2"); fi
    args+=(hidden yes)
    exec /run/wrappers/bin/sudo @networkmanager@/bin/nmcli "${args[@]}"
}

case "$command" in
help)
    print_help
    ;;
list)
    exec @networkmanager@/bin/nmcli device wifi list
    ;;
status)
    exec @networkmanager@/bin/nmcli device status
    ;;
connect)
    connect_network "$@"
    ;;
open)
    connect_open_network "$@"
    ;;
connections)
    exec @networkmanager@/bin/nmcli connection show
    ;;
forget)
    forget_connection "$@"
    ;;
hidden)
    connect_hidden_network "$@"
    ;;
*)
    echo 'Usage: kiosk-wifi {list|status|connect|open|connections|forget|hidden|help} [ARGS...]' >&2
    exit 2
    ;;
esac
