set -eu

command="${1:-help}"
if [ "$#" -gt 0 ]; then shift; fi
bluetoothctl=/run/wrappers/bin/sudo
controller=@bluez@/bin/bluetoothctl

print_help() {
    cat <<'HELP'
Usage: kiosk-bt COMMAND [ARGS...]

Commands:
  status                       Show controller and connected devices
  scan [SECONDS]               Scan for nearby devices (default: 10)
  paired                       List paired devices
  pair [SCAN_SECONDS]          Scan and interactively pair a device (default: 15)
  connect ADDRESS              Connect to a device
  disconnect ADDRESS           Disconnect a device
  forget ADDRESS               Remove a paired device
  power on|off                 Turn Bluetooth power on or off
  help                         Show this help
HELP
}

show_status() {
    "$bluetoothctl" "$controller" show
    "$bluetoothctl" "$controller" devices Connected
}

scan_devices() {
    local seconds="${1:-10}"
    if ! [[ "$seconds" =~ ^[0-9]+$ ]] || [ "$seconds" -lt 1 ] || [ "$seconds" -gt 120 ]; then
        echo 'Usage: kiosk-bt scan [SECONDS] (1-120)' >&2
        exit 2
    fi
    "$bluetoothctl" "$controller" power on
    "$bluetoothctl" "$controller" --timeout "$seconds" scan on
    "$bluetoothctl" "$controller" devices
}

pair_device() {
    set -euo pipefail
    local seconds="${1:-15}"
    if ! [[ "$seconds" =~ ^[0-9]+$ ]] || [ "$seconds" -lt 1 ] || [ "$seconds" -gt 120 ]; then
        echo 'Usage: kiosk-bt pair [SCAN_SECONDS] (1-120)' >&2
        exit 2
    fi
    "$bluetoothctl" "$controller" power on
    echo "Looking for nearby Bluetooth devices for $seconds seconds..."
    "$bluetoothctl" "$controller" --timeout "$seconds" scan on
    mapfile -t devices < <("$bluetoothctl" "$controller" devices | @gnused@/bin/sed -nE 's/^Device ([[:xdigit:]:]{17}) (.*)$/\1|\2/p')
    if [ "${#devices[@]}" -eq 0 ]; then
        echo 'No Bluetooth devices found. Put the keyboard in pairing mode and try again.' >&2
        exit 1
    fi
    echo
    echo 'Nearby devices:'
    for index in "${!devices[@]}"; do
        local entry="${devices[$index]}"
        printf '  %d) %s\n' "$((index + 1))" "${entry#*|}"
    done
    echo
    read -r -p 'Enter the keyboard number to pair: ' choice
    if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt "${#devices[@]}" ]; then
        echo 'Enter one of the listed numbers.' >&2
        exit 2
    fi
    local entry="${devices[$((choice - 1))]}"
    local address="${entry%%|*}"
    local name="${entry#*|}"
    echo "Pairing with $name ($address). Follow any passkey prompt."
    local init_file
    init_file="$(mktemp)"
    trap 'rm -f "$init_file"' EXIT
    {
        echo 'power on'
        echo 'agent KeyboardDisplay'
        echo 'default-agent'
        echo "pair $address"
        echo "trust $address"
        echo "connect $address"
    } >"$init_file"
    "$bluetoothctl" "$controller" --agent KeyboardDisplay --init-script "$init_file"
}

control_device() {
    if [ "$#" -ne 1 ]; then
        echo "Usage: kiosk-bt $command XX:XX:XX:XX:XX:XX" >&2
        exit 2
    fi
    local action
    case "$command" in
    connect) action=connect ;;
    disconnect) action=disconnect ;;
    forget) action=remove ;;
    esac
    exec "$bluetoothctl" "$controller" "$action" "$1"
}

set_power() {
    if [ "$#" -ne 1 ] || { [ "$1" != on ] && [ "$1" != off ]; }; then
        echo 'Usage: kiosk-bt power on|off' >&2
        exit 2
    fi
    exec "$bluetoothctl" "$controller" power "$1"
}

case "$command" in
help) print_help ;;
status) show_status ;;
scan) scan_devices "$@" ;;
paired) exec "$bluetoothctl" "$controller" devices Paired ;;
pair) pair_device "$@" ;;
connect | disconnect | forget) control_device "$@" ;;
power) set_power "$@" ;;
*)
    echo 'Usage: kiosk-bt {status|scan|paired|pair|connect|disconnect|forget|power|help} [ARGS...]' >&2
    exit 2
    ;;
esac
