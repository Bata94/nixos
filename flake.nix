{
  description = "Bata NixOS Flake";

  # TODO: Check if correct impl.; In old config it was set under nix.settings...
  nixConfig = {
    trusted-substituters = [
      "https://cachix.cachix.org"
      "https://nixpkgs.cachix.org"
      "https://nix-community.cachix.org"
    ];
    trusted-public-keys = [
      "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM="
      "nixpkgs.cachix.org-1:q91R6hxbwFvDqTSDKwDAV4T5PxqXGxswD8vhONFMeOE="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland = {
      url = "github:hyprwm/Hyprland";
      # inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprgrass = {
      url = "github:horriblename/hyprgrass";
      inputs.hyprland.follows = "hyprland"; # IMPORTANT
    };
    quickshell = {
      url = "git+https://github.com/quickshell-mirror/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:LnL7/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v0.4.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.url = "github:bata94/nixvim-conf";

    auto-aspm = {
      url = "github:notthebee/AutoASPM";
      flake = false;
    };

    colmena.url = "github:zhaofengli/colmena";

    nix-index-database = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # secrets = {
    #   url = "git+ssh://git@github.com/bata94/nixos-secrets.git";
    #   flake = false;
    # };

    nix-colors.url = "github:misterio77/nix-colors";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    nixos-hardware,
    nix-darwin,
    home-manager,
    lanzaboote,
    ...
  } @ inputs: let
    inherit (self) outputs;
  in {
    nixosConfigurations = {
      # coruscant = nixpkgs.lib.nixosSystem {
      #   system = "x86_64-linux";
      #   specialArgs = {inherit inputs outputs;};
      #   modules = [
      #     ./hosts/nixos/coruscant
      #     inputs.disko.nixosModules.disko
      #   ];
      # };

      bespin = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs outputs;};
        modules = [
          ./hosts/nixos/bespin
          # nixos-hardware.nixosModules.cpu.intel
          # nixos-hardware.nixosModules.common.pc.vm
          inputs.disko.nixosModules.disko
        ];
      };

      naboo = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs outputs;};
        modules = [
          ./hosts/nixos/naboo
          nixos-hardware.nixosModules.common-cpu-intel
          nixos-hardware.nixosModules.common-pc
          # nixos-hardware.nixosModules.common.pc.vm
          inputs.disko.nixosModules.disko
        ];
      };

      anakin = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs outputs;};
        modules = [
          # lanzaboote.nixosModules.lanzaboote
          ./hosts/nixos/anakin
          # nixos-hardware.nixosModules.dell-xps-17-9710-intel
          # inputs.disko.nixosModules.disko
        ];
      };

      grievous = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs outputs;};
        modules = [
          lanzaboote.nixosModules.lanzaboote
          ./hosts/nixos/grievous
          nixos-hardware.nixosModules.microsoft-surface-pro-intel
          inputs.disko.nixosModules.disko
        ];
      };
    };

    homeConfigurations = {
      # "bata@coruscant" = home-manager.lib.homeManagerConfiguration {
      #   pkgs = nixpkgs.legacyPackages."x86_64-linux";
      #   extraSpecialArgs = {inherit inputs outputs;};
      #   modules = [./users/bata/coruscant.nix];
      # };

      "bata@bespin" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages."x86_64-linux";
        extraSpecialArgs = {
          inherit inputs outputs;
          hostName = "bespin";
        };
        modules = [./users/bata/bespin.nix];
      };

      "bata@naboo" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages."x86_64-linux";
        extraSpecialArgs = {
          inherit inputs outputs;
          hostName = "naboo";
        };
        modules = [./users/bata/naboo.nix];
      };

      "bata@anakin" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages."x86_64-linux";
        extraSpecialArgs = {
          inherit inputs outputs;
          hostName = "anakin";
        };
        modules = [./users/bata/anakin.nix];
      };

      "bata@grievous" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages."x86_64-linux";
        extraSpecialArgs = {
          inherit inputs outputs;
          hostName = "grievous";
        };
        modules = [./users/bata/grievous.nix];
      };
    };

    darwinConfigurations = {
      solo = nix-darwin.lib.darwinSystem {
        specialArgs = {
          inherit inputs outputs;
        };
        modules = [
          home-manager.darwinModules.home-manager
          {home-manager.extraSpecialArgs = {inherit inputs;};}

          ./hosts/darwin/solo
        ];
      };
    };
  };
}
