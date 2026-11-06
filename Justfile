timestamp := `date -u +%Y%m%dT%H%M%SZ`
iso_output := "kiosk-output/google-form-kiosk-" + timestamp + ".iso"

default:
    just --list

build:
    nix --extra-experimental-features "nix-command flakes" build "path:$PWD#iso"
    mkdir -p kiosk-output
    cp -L result/iso/google-form-kiosk.iso "{{iso_output}}"
    echo "Built ISO: {{iso_output}}"

setup:
    scripts/setup.sh
