{
  description = "NixOS + Home Manager + dev shells (Rust, gaming)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    umu.url = "github:Open-Wine-Components/umu-launcher?dir=packaging/nix";
  };

  nixConfig = {
    extra-substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  outputs =
    { self, nixpkgs, nixpkgs-stable, home-manager, umu, ... }@inputs:
    let
      vars = {
        system = "x86_64-linux";
        user = "erel";
        hostname = "linux";
      };

      pkgs-unstable = import nixpkgs {
        inherit (vars) system;
        config = {
          allowUnfree = true;
          problems.handlers.posthog.broken = "ignore";
        };
      };
      pkgs-stable = import nixpkgs-stable {
        inherit (vars) system;
        config.allowUnfree = true;
      };

      all-packages = import ./packages.nix {
        pkgs = pkgs-unstable;
        pkgs-stable = pkgs-stable;
      };

      linuxModules = [
        { nixpkgs.hostPlatform = vars.system; }
        ./hosts/linux/hardware-configuration.nix
        ./hosts/linux/default.nix
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "bak";
          home-manager.users.${vars.user} = { pkgs, ... }: {
            imports = [ ./home/erel/niri.nix ];
            home.packages = all-packages.userPkgs;
            home.stateVersion = "26.05";
            home.enableNixpkgsReleaseCheck = false;
          };
        }
      ];

      linuxConfig = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs vars all-packages; };
        modules = linuxModules;
      };

      rustDevShell = import ./shells/rust-web.nix {
        pkgs = pkgs-unstable;
        pkgs-stable = pkgs-stable;
      };

      homeNiri = home-manager.lib.homeManagerConfiguration {
        pkgs = pkgs-unstable;
        extraSpecialArgs = { inherit inputs; };
        modules = [
          ./home/erel/niri.nix
          {
            home.username = vars.user;
            home.homeDirectory = "/home/${vars.user}";
            home.packages = all-packages.userPkgs;
            home.stateVersion = "26.05";
            home.enableNixpkgsReleaseCheck = false;
          }
        ];
      };
    in
    {
      nixosConfigurations = {
        ${vars.hostname} = linuxConfig;
        mainFlake = linuxConfig;
      };

      homeConfigurations."home@niri" = homeNiri;

      devShells.${vars.system} = {
        rust-env = rustDevShell;
        rust-web = rustDevShell;
        heroic = import ./shells/heroic.nix {
          pkgs = pkgs-unstable;
          inherit umu;
          system = vars.system;
        };
        all = import ./shells/all.nix {
          pkgs = pkgs-unstable;
          pkgs-stable = pkgs-stable;
          inherit umu;
          system = vars.system;
        };
        default = rustDevShell;
      };
    };
}
