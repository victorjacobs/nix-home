{
  inputs = {
    nixpkgs = {
      url = "github:nixos/nixpkgs/nixos-26.11";
    };

    nixpkgs-unstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager/6a13737c0ed27c7c285f59e3be423ed972aa605f";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    nixpkgs-unstable,
    home-manager,
    ...
  }: let
    system = "aarch64-darwin";

    pkgs = import nixpkgs {
      inherit system;
      overlays = [
        (_final: prev: {
          # Override direnv to skip tests (they fail on macOS)
          direnv = prev.direnv.overrideAttrs (_old: {
            doCheck = false;
          });
        })
      ];
    };

    pkgsUnstable = import nixpkgs-unstable {
      inherit system;
      config.allowUnfree = true;
      overlays = [
        (import ./overlays/codex.nix)
      ];
    };
  in {
    devShells.aarch64-darwin.default = pkgs.mkShell {
      packages = with pkgs; [
        nil
        alejandra
        statix
      ];
    };

    homeConfigurations = {
      "vjacobs-mac" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;

        extraSpecialArgs = {inherit pkgsUnstable;};

        modules =
          [./home.nix]
          ++ [
            {
              home.username = "victor";
              home.homeDirectory = "/Users/victor";
            }
          ];
      };
    };
  };
}
