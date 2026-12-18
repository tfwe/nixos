{
  description = "Declarative NixOS 26.11 fleet (XPS 15 7590, Raspberry Pi 4 via pi-nixos, Desktop PC)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hermes-agent.url = "github:NousResearch/hermes-agent";

    # Keep pi-nixos on its own pinned lock to avoid disrupting the live Pi.
    pi-nixos.url = "github:tfwe/pi-nixos";
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    plasma-manager,
    nixos-hardware,
    disko,
    lanzaboote,
    sops-nix,
    nixos-wsl,
    hermes-agent,
    pi-nixos,
  }@inputs: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    deployPkg = pkgs.writeShellApplication {
      name = "deploy";
      runtimeInputs = with pkgs; [
        git
        jq
        nix
        openssh
      ];
      text = builtins.readFile ./scripts/deploy.sh;
    };
  in {
    formatter.${system} = pkgs.nixfmt;

    devShells.${system}.default = pkgs.mkShell {
      packages = with pkgs; [
        age
        deadnix
        nixfmt
        shellcheck
        sops
        ssh-to-age
        statix
      ];
    };

    packages.${system} = (import ./pkgs pkgs) // {
      deploy = deployPkg;
      xps-installer-iso = self.nixosConfigurations.xps-installer.config.system.build.isoImage;
      pc-wsl-tarball = self.nixosConfigurations.pc-wsl.config.system.build.tarballBuilder;
    };

    apps.${system}.deploy = {
      type = "app";
      program = "${deployPkg}/bin/deploy";
    };

    nixosConfigurations = {
      xps = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs self; };
        modules = [
          nixos-hardware.nixosModules.dell-xps-15-7590-nvidia
          disko.nixosModules.disko
          sops-nix.nixosModules.sops
          ./hosts/xps/disko.nix
          ./hosts/xps
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              extraSpecialArgs = { inherit inputs self; };
              sharedModules = [
                plasma-manager.homeModules.plasma-manager
                hermes-agent.homeManagerModules.default
              ];
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              users.carlo = import ./home/carlo/xps.nix;
            };
          }
        ];
      };

      pc = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs self; };
        modules = [
          lanzaboote.nixosModules.lanzaboote
          sops-nix.nixosModules.sops
          ./hosts/pc
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              extraSpecialArgs = { inherit inputs self; };
              sharedModules = [
                plasma-manager.homeModules.plasma-manager
                hermes-agent.homeManagerModules.default
              ];
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              users.carlo = import ./home/carlo/pc.nix;
            };
          }
        ];
      };

      pc-wsl = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs self; };
        modules = [
          nixos-wsl.nixosModules.default
          sops-nix.nixosModules.sops
          ./hosts/pc-wsl
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              extraSpecialArgs = { inherit inputs self; };
              sharedModules = [ hermes-agent.homeManagerModules.default ];
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              users.carlo = import ./home/carlo/pc-wsl.nix;
            };
          }
        ];
      };

      xps-installer = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs self; };
        modules = [
          ./hosts/xps-installer
        ];
      };

      inherit (pi-nixos.nixosConfigurations) pi pi-bootstrap;
    };
  };
}
