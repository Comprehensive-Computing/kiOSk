#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
CONFIG_FILE="$PROJECT_DIR/config.json"

if ! command -v yq >/dev/null 2>&1; then
    printf 'Error: yq is required to update the configuration files.\n' >&2
    printf 'Install yq (https://github.com/mikefarah/yq) and rerun this script.\n' >&2
    exit 1
fi

if [[ ! -f "$CONFIG_FILE" ]]; then
    printf 'Error: required configuration file is missing: %s\n' "$CONFIG_FILE" >&2
    exit 1
fi

prompt() {
    local label=$1 current=$2 answer
    read -r -p "$label [$current]: " answer
    REPLY=${answer:-$current}
}

prompt_yes_no() {
    local label=$1 current=$2 answer
    while true; do
        read -r -p "$label [$current]: " answer
        answer=${answer:-$current}
        case "$answer" in
        [Yy] | [Yy][Ee][Ss])
            REPLY=true
            return
            ;;
        [Nn] | [Nn][Oo])
            REPLY=false
            return
            ;;
        *) printf 'Please answer y or n.\n' ;;
        esac
    done
}

prompt_duration_ms() {
    local label=$1 current=$2 answer
    while true; do
        prompt "$label (seconds)" "$current"
        answer=$REPLY
        if [[ "$answer" =~ ^([0-9]+)(\.([0-9]{1,3}))?$ ]]; then
            local whole=${BASH_REMATCH[1]} fraction=${BASH_REMATCH[3]:-0}
            fraction="${fraction}000"
            fraction=${fraction:0:3}
            REPLY=$((10#$whole * 1000 + 10#$fraction))
            return
        fi
        printf 'Please enter seconds as a number with up to 3 decimal places.\n'
    done
}

configure_authorized_keys() {
    local key_input key_file
    prompt 'Admin SSH public key (file path, key text, or current)' 'none'
    key_input=$REPLY
    authorized_keys="$PROJECT_DIR/authorized_keys"

    case "$key_input" in
    none | '')
        : > "$authorized_keys"
        ;;
    current)
        for candidate in \
            "$HOME/.ssh/id_ed25519.pub" \
            "$HOME/.ssh/id_ecdsa.pub" \
            "$HOME/.ssh/id_rsa.pub"; do
            if [[ -r "$candidate" ]]; then
                key_file=$candidate
                break
            fi
        done
        if [[ -z "${key_file:-}" ]]; then
            printf 'No readable public SSH key found in ~/.ssh.\n' >&2
            return 1
        fi
        cat "$key_file" > "$authorized_keys"
        printf 'Added public key from %s.\n' "$key_file"
        ;;
    *)
        if [[ -f "$key_input" && -r "$key_input" ]]; then
            cat "$key_input" > "$authorized_keys"
            printf 'Added public key(s) from %s.\n' "$key_input"
        else
            printf '%s\n' "$key_input" > "$authorized_keys"
            printf 'Added the provided public key.\n'
        fi
        ;;
    esac
}

printf 'Kiosk configuration\n'
printf 'Press Enter to keep the value shown in brackets.\n\n'

current_url=$(yq -r '.homepage.url' "$CONFIG_FILE")
prompt 'Published form URL' "$current_url"
form_url=$REPLY
current_submit=$(yq -r '.homepage.submitResetDelayMs / 1000' "$CONFIG_FILE")
prompt_duration_ms 'Delay after form submission' "$current_submit"
submit_delay=$REPLY
current_idle=$(yq -r '.homepage.idleResetMs / 1000' "$CONFIG_FILE")
prompt_duration_ms 'Reset after idle time' "$current_idle"
idle_delay=$REPLY
export FORM_URL="$form_url" SUBMIT_DELAY="$submit_delay" IDLE_DELAY="$idle_delay"
yq -i '.homepage.url = strenv(FORM_URL) | .homepage.submitResetDelayMs = env(SUBMIT_DELAY) | .homepage.idleResetMs = env(IDLE_DELAY)' "$CONFIG_FILE"

current_ssid=$(yq -r '.wifi.ssid' "$CONFIG_FILE")
prompt 'Wi-Fi network name (SSID)' "$current_ssid"
wifi_ssid=$REPLY
current_password=$(yq -r '.wifi.password' "$CONFIG_FILE")
if [[ -n "$current_password" ]]; then
    password_hint='configured; leave blank to keep it'
else
    password_hint='none (open network)'
fi
read -r -s -p "Wi-Fi password [$password_hint; enter 'none' to clear]: " wifi_password
printf '\n'
if [[ "$wifi_password" == none ]]; then
    wifi_password=''
elif [[ -z "$wifi_password" && -n "$current_password" ]]; then
    wifi_password=$current_password
fi
export WIFI_SSID="$wifi_ssid" WIFI_PASSWORD="$wifi_password"
yq -i '.wifi.ssid = strenv(WIFI_SSID) | .wifi.password = strenv(WIFI_PASSWORD)' "$CONFIG_FILE"

current_enabled=$(yq -r '.bluetooth.autoPair.enabled' "$CONFIG_FILE")
if [[ "$current_enabled" == true ]]; then enabled_default=y; else enabled_default=n; fi
prompt_yes_no 'Enable automatic Bluetooth pairing' "$enabled_default"
auto_pair_enabled=$REPLY
yq -i ".bluetooth.autoPair.enabled = $auto_pair_enabled" "$CONFIG_FILE"

printf '\nCurrent automatic-pairing devices:\n'
yq -r '.bluetooth.autoPair.devices[]? | select((.name // "") != "" and (.address // "") != "") | "  \(.name) — \(.address)"' "$CONFIG_FILE"
device_count=$(yq '.bluetooth.autoPair.devices | length' "$CONFIG_FILE")
configured_device_count=$(yq '[.bluetooth.autoPair.devices[]? | select((.name // "") != "" and (.address // "") != "")] | length' "$CONFIG_FILE")
if (( device_count > 0 )); then
    replace_devices_default=n
    if (( configured_device_count < device_count )); then
        printf 'The device list contains an incomplete entry that needs to be configured or removed.\n'
        replace_devices_default=y
    fi
    prompt_yes_no 'Replace the Bluetooth device list' "$replace_devices_default"
    replace_devices=$REPLY
else
    replace_devices=$auto_pair_enabled
fi
if [[ "$replace_devices" == true ]]; then
    yq -i '.bluetooth.autoPair.devices = []' "$CONFIG_FILE"
    device_count=0
    while true; do
        prompt 'Bluetooth device name (leave blank to finish)' ''
        device_name=$REPLY
        if [[ -z "$device_name" ]]; then
            if [[ "$auto_pair_enabled" == true && "$device_count" -eq 0 ]]; then
                printf 'Add at least one device when automatic pairing is enabled.\n'
                continue
            fi
            break
        fi
        prompt 'Bluetooth device address' ''
        device_address=$REPLY
        while [[ ! "$device_address" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]]; do
            printf 'Enter a Bluetooth address in the form 01:23:45:67:89:AB.\n'
            prompt 'Bluetooth device address' ''
            device_address=$REPLY
        done
        export DEVICE_NAME="$device_name" DEVICE_ADDRESS="$device_address"
        yq -i '.bluetooth.autoPair.devices += [{"name": strenv(DEVICE_NAME), "address": strenv(DEVICE_ADDRESS)}]' "$CONFIG_FILE"
        device_count=$((device_count + 1))
    done
fi

printf '\nSSH access for the admin account\n'
printf 'Enter none to disable SSH key access, current to copy a public key from ~/.ssh, or provide a public key file or key line.\n'
configure_authorized_keys

printf '\nConfiguration updated in %s.\n' "$CONFIG_FILE"
