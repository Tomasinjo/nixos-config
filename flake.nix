{
  description = "Zenki Home Server & Gaming Rig, Lenko Laptop";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.05";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    yazi = {
      url = "github:sxyazi/yazi";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri-flake = {
      url = "github:epireyn/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    punktfunk = {
      # game streaming; nix-stable follows releases, nix-canary is nightly main
      url = "git+https://git.unom.io/unom/punktfunk?ref=nix-stable";
      # nixpkgs deliberately does not follow punktfunk: their pin tracks nixos-unstable
      # and we stay on stable. punktfunk then builds from source against our nixpkgs
      # (needed for GPU driver loading anyway). Do NOT set
      # inputs.punktfunk.inputs.nixpkgs.follows either, it disables their binary cache.
    };
    deepseek-harness = {
      # Nix packaging for the DeepSeek Harness (dsh) agent CLI: NixOS module,
      # bundles and presets
      url = "github:moraxyc/deepseek-harness.nix";
      # nixpkgs deliberately does not follow: their packages are prebuilt in their
      # cachix against their own unstable pin. We consume those cached outputs via
      # programs.dsh.package instead of rebuilding the node workspace against our
      # stable nixpkgs.
    };
  };

  outputs = {
    self,
    nixpkgs,
    nixvim,
    nur,
    home-manager,
    yazi,
    lanzaboote,
    niri-flake,
    noctalia,
    noctalia-greeter,
    sops-nix,
    punktfunk,
    deepseek-harness,
    ...
  }@inputs: let
    vars = import ./vars.nix;
  in {
    nixosConfigurations = {
      zenki = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs vars self; };
        modules = [
          ./hosts/zenki/configuration.nix
          punktfunk.nixosModules.default
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.sharedModules = [ nixvim.homeModules.nixvim ];
            home-manager.users.tom = ./home-manager/users/tom.nix;
            home-manager.extraSpecialArgs = { inherit inputs vars; hostName = "zenki"; };
          }
          sops-nix.nixosModules.sops
        ];
      };

      lenko = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs vars self; };
        modules = [
          ./hosts/lenko/configuration.nix
          punktfunk.nixosModules.default
          deepseek-harness.nixosModules.default
          home-manager.nixosModules.home-manager
          nur.modules.nixos.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.sharedModules = [ nixvim.homeModules.nixvim ];
            home-manager.users.tom = ./home-manager/users/tom.nix;
            home-manager.extraSpecialArgs = { inherit inputs vars; hostName = "lenko"; };
          }
          lanzaboote.nixosModules.lanzaboote
          ({ pkgs, lib, ... }: {

            # lanzaboote replaces systemd-boot, the following ensures it is disabled even though the host config might have boot.loader.systemd-boot.enable set to true
            boot.loader.systemd-boot.enable = lib.mkForce false;
            
            boot.lanzaboote = {
              enable = true;
              pkiBundle = "/var/lib/sbctl";
            };
          })
          niri-flake.nixosModules.niri
          sops-nix.nixosModules.sops
        ];
      };


      horse = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs vars self; };
        modules = [
          ./hosts/horse/configuration.nix
          home-manager.nixosModules.home-manager
          nur.modules.nixos.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.sharedModules = [ nixvim.homeModules.nixvim ];
            home-manager.users.tom = ./home-manager/users/tom.nix;
            home-manager.extraSpecialArgs = { inherit inputs vars; hostName = "horse"; };
          }
          niri-flake.nixosModules.niri
          sops-nix.nixosModules.sops
        ];
      };

      sensei = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs vars self; };
        modules = [
          ./hosts/sensei/configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.sharedModules = [ nixvim.homeModules.nixvim ];
            home-manager.users.tom = ./home-manager/users/tom.nix;
            home-manager.extraSpecialArgs = { inherit inputs vars; hostName = "sensei"; };
          }
          sops-nix.nixosModules.sops
        ];
      };

      boarder = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs vars self; };
        modules = [
          ./hosts/boarder/configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.sharedModules = [ nixvim.homeModules.nixvim ];
            home-manager.users.tom = ./home-manager/users/tom.nix;
            home-manager.extraSpecialArgs = { inherit inputs vars; hostName = "boarder"; };
          }
          sops-nix.nixosModules.sops
        ];
      };
    };
  };
}
