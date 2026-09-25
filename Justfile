default:
    just --list

build:
    nix --extra-experimental-features "nix-command flakes" build "path:$PWD#iso"
    echo "Built ISO:"
    find -L result -type f -name '*.iso' -print
