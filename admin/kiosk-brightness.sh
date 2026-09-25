    set -eu
    backlight=/sys/class/backlight/intel_backlight
    if [ ! -r "$backlight/max_brightness" ] || [ ! -r "$backlight/brightness" ]; then
      echo 'Intel backlight interface is unavailable.' >&2
      exit 1
    fi
    maximum=$(cat "$backlight/max_brightness")
    current=$(cat "$backlight/brightness")
    if [ "$maximum" -lt 1 ]; then
      echo 'Invalid maximum brightness reported by the backlight device.' >&2
      exit 1
    fi

    write_level() {
      printf '%s\n' "$1" | /run/wrappers/bin/sudo @coreutils@/bin/tee "$backlight/brightness" >/dev/null
      printf 'Brightness set to %s/%s (%s%%).\n' "$1" "$maximum" "$(( $1 * 100 / maximum ))"
    }

    print_usage() {
      echo 'Usage: kiosk-brightness [get|max|set VALUE|percent VALUE]' >&2
    }

    set_raw_level() {
      if [ "$#" -ne 1 ] || ! [[ "$1" =~ ^[0-9]+$ ]]; then
        echo 'Usage: kiosk-brightness set VALUE' >&2
        exit 2
      fi
      local level=$((10#$1))
      if [ "$level" -gt "$maximum" ]; then
        echo "Brightness must be between 0 and $maximum." >&2
        exit 2
      fi
      write_level "$level"
    }

    set_percent() {
      if [ "$#" -ne 1 ] || ! [[ "$1" =~ ^[0-9]+$ ]] || [ "$1" -gt 100 ]; then
        echo 'Usage: kiosk-brightness percent 0-100' >&2
        exit 2
      fi
      local percent=$((10#$1))
      write_level "$((maximum * percent / 100))"
    }

    show_brightness() {
      if [ "$#" -gt 0 ]; then
        print_usage
        exit 2
      fi
      printf 'Brightness: %s/%s (%s%%)\n' "$current" "$maximum" "$((current * 100 / maximum))"
    }

    action="${1:-get}"
    if [ "$#" -gt 0 ]; then shift; fi
    case "$action" in
      get)
        show_brightness "$@"
        ;;
      max)
        if [ "$#" -ne 0 ]; then
          echo 'Usage: kiosk-brightness max' >&2
          exit 2
        fi
        printf '%s\n' "$maximum"
        ;;
      set)
        set_raw_level "$@"
        ;;
      percent)
        set_percent "$@"
        ;;
      *)
        if [ "$#" -eq 0 ] && [[ "$action" =~ ^[0-9]+$ ]] && [ "$action" -le 100 ]; then
          percent=$((10#$action))
          write_level "$((maximum * percent / 100))"
        else
          print_usage
          exit 2
        fi
        ;;
    esac
