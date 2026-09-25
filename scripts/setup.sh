#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
CONFIG_DIR="$PROJECT_DIR/cfg"

if ! command -v yq >/dev/null 2>&1; then
    printf 'Error: yq is required to update the configuration files.\n' >&2
    printf 'Install yq (https://github.com/mikefarah/yq) and rerun this script.\n' >&2
    exit 1
fi

for config in homepage.json wifi.json bluetooth.json; do
    if [[ ! -f "$CONFIG_DIR/$config" ]]; then
        printf 'Error: required configuration file is missing: %s\n' "$CONFIG_DIR/$config" >&2
        exit 1
    fi
done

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

printf 'Kiosk configuration\n'
printf 'Press Enter to keep the value shown in brackets.\n\n'

homepage="$CONFIG_DIR/homepage.json"
current_url=$(yq -r '.url' "$homepage")
prompt 'Published form URL' "$current_url"
form_url=$REPLY
current_submit=$(yq -r '.submitResetDelayMs / 1000' "$homepage")
prompt_duration_ms 'Delay after form submission' "$current_submit"
submit_delay=$REPLY
current_idle=$(yq -r '.idleResetMs / 1000' "$homepage")
prompt_duration_ms 'Reset after idle time' "$current_idle"
idle_delay=$REPLY
export FORM_URL="$form_url" SUBMIT_DELAY="$submit_delay" IDLE_DELAY="$idle_delay"
yq -i '.url = strenv(FORM_URL) | .submitResetDelayMs = env(SUBMIT_DELAY) | .idleResetMs = env(IDLE_DELAY)' "$homepage"

wifi="$CONFIG_DIR/wifi.json"
current_ssid=$(yq -r '.ssid' "$wifi")
prompt 'Wi-Fi network name (SSID)' "$current_ssid"
wifi_ssid=$REPLY
current_password=$(yq -r '.password' "$wifi")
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
yq -i '.ssid = strenv(WIFI_SSID) | .password = strenv(WIFI_PASSWORD)' "$wifi"

bluetooth="$CONFIG_DIR/bluetooth.json"
current_enabled=$(yq -r '.autoPair.enabled' "$bluetooth")
if [[ "$current_enabled" == true ]]; then enabled_default=y; else enabled_default=n; fi
prompt_yes_no 'Enable automatic Bluetooth pairing' "$enabled_default"
yq -i ".autoPair.enabled = $REPLY" "$bluetooth"

printf '\nCurrent automatic-pairing devices:\n'
yq -r '.autoPair.devices[]? | select((.name // "") != "" and (.address // "") != "") | "  \(.name) — \(.address)"' "$bluetooth"
device_count=$(yq '.autoPair.devices | length' "$bluetooth")
configured_device_count=$(yq '[.autoPair.devices[]? | select((.name // "") != "" and (.address // "") != "")] | length' "$bluetooth")
if (( device_count == 0 )); then
    prompt_yes_no 'Add Bluetooth devices' n
else
    replace_devices_default=n
    if (( configured_device_count < device_count )); then
        printf 'The device list contains an incomplete entry that needs to be configured or removed.\n'
        replace_devices_default=y
    fi
    prompt_yes_no 'Replace the Bluetooth device list' "$replace_devices_default"
fi
if [[ "$REPLY" == true ]]; then
    yq -i '.autoPair.devices = []' "$bluetooth"
    while true; do
        prompt 'Bluetooth device name (leave blank to finish)' ''
        device_name=$REPLY
        [[ -z "$device_name" ]] && break
        prompt 'Bluetooth device address' ''
        device_address=$REPLY
        while [[ ! "$device_address" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]]; do
            printf 'Enter a Bluetooth address in the form 01:23:45:67:89:AB.\n'
            prompt 'Bluetooth device address' ''
            device_address=$REPLY
        done
        export DEVICE_NAME="$device_name" DEVICE_ADDRESS="$device_address"
        yq -i '.autoPair.devices += [{"name": strenv(DEVICE_NAME), "address": strenv(DEVICE_ADDRESS)}]' "$bluetooth"
    done
fi

printf '\nConfiguration updated in %s.\n' "$CONFIG_DIR"
