{
  inputs = {
    nixpkgs = {
      url = "github:nixos/nixpkgs/nixos-26.11";
    };

    nixpkgs-unstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    nixpkgs-unstable,
    home-manager,
    ...
  }: let
    systems = ["aarch64-darwin" "aarch64-linux"];
    forAllSystems = nixpkgs.lib.genAttrs systems;

    packageSets = forAllSystems (system: {
      stable = import nixpkgs {
        inherit system;
        overlays = nixpkgs.lib.optionals (system == "aarch64-darwin") [
          (_final: prev: {
            # direnv's tests fail on macOS.
            direnv = prev.direnv.overrideAttrs (_old: {
              doCheck = false;
            });
          })
        ];
      };

      unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
        overlays = [(import ./overlays/codex.nix)];
      };
    });

    profiles = {
      vjacobs-mac = {
        system = "aarch64-darwin";
        username = "victor";
        homeDirectory = "/Users/victor";
        modules = [./profiles/mac.nix];
      };
      vjacobs-linux = {
        system = "aarch64-linux";
        username = "vjacobs";
        homeDirectory = "/home/vjacobs";
        modules = [./profiles/linux.nix];
      };
    };

    homeConfigurations = builtins.mapAttrs (_name: profile:
      home-manager.lib.homeManagerConfiguration {
        pkgs = packageSets.${profile.system}.stable;
        extraSpecialArgs = {pkgsUnstable = packageSets.${profile.system}.unstable;};
        modules =
          [
            ./home.nix
            {
              home = {inherit (profile) username homeDirectory;};
            }
          ]
          ++ profile.modules;
      })
    profiles;
  in {
    inherit homeConfigurations;

    devShells = forAllSystems (system: {
      default = packageSets.${system}.stable.mkShell {
        packages = with packageSets.${system}.stable; [
          nil
          alejandra
          statix
        ];
      };
    });

    checks = forAllSystems (system:
      builtins.mapAttrs (name: _profile: homeConfigurations.${name}.activationPackage)
      (nixpkgs.lib.filterAttrs (_name: profile: profile.system == system) profiles));
  };
}
