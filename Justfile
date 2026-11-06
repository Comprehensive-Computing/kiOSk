timestamp := `date -u +%Y%m%dT%H%M%SZ`
iso_output := "kiosk-output/google-form-kiosk-" + timestamp + ".iso"

default:
    just --list

build:
    #!/usr/bin/env bash
    set -euo pipefail
    nix --extra-experimental-features "nix-command flakes" build "path:$PWD#iso"
    shopt -s nullglob
    iso_files=(result/iso/*.iso)
    if (( ${#iso_files[@]} != 1 )); then
        printf 'Expected one ISO in result/iso/, found %s\n' "${#iso_files[@]}" >&2
        exit 1
    fi
    mkdir -p kiosk-output
    cp -L "${iso_files[0]}" "{{iso_output}}"
    echo "Built ISO: {{iso_output}}"

setup:
    scripts/setup.sh
