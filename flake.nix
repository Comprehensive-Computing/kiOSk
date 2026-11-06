{
  description = "Installable Google Forms x86 kiosk ISO";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";

      installed = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ ./nix/installed-system.nix ];
      };

      kioskIso = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          installedSystem = installed.config.system.build.toplevel;
        };
        modules = [ ./nix/live-iso.nix ];
      };
    in
    {
      nixosConfigurations.kiosk = installed;
      nixosConfigurations.kioskIso = kioskIso;
      packages.${system} = {
        default = kioskIso.config.system.build.isoImage;
        iso = kioskIso.config.system.build.isoImage;
        installed = installed.config.system.build.toplevel;
      };
    };
}
