{
  description = "Declarative NixOS 26.11 fleet (XPS 15 7590, Raspberry Pi 4, Desktop PC)";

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

    # Pinned to the nixpkgs revision pi-nixos used, so this copy evaluates the same Pi.
    govee-lights.url = "github:tfwe/govee-lights";
    # Pinned to the nixpkgs revision pi-nixos used, so this copy evaluates the same Pi.
    digest-board.url = "github:tfwe/digest-board";
    # Pinned to the nixpkgs revision pi-nixos used, so this copy evaluates the same Pi.
    jobsearch-serve.url = "github:tfwe/jobsearch-serve";
    # Pinned to the nixpkgs revision pi-nixos used, so this copy evaluates the same Pi.
    llm-arbiter.url = "github:tfwe/llm-arbiter";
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
    govee-lights,
    digest-board,
    jobsearch-serve,
    llm-arbiter,
    ...
  }@inputs: let
    adminPubKeys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHNx18NSj3eSyULkt6szSC8a7Binsdon+SbCf9rOZRc2 carlo@pc"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAsSWCDkWxwQE+oSMKQph1g3dl/iy6Mx4zQCYbae9tun carlo@xps"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJVhCKzgFP32jJSu6WmwXi5WNO0tj5WouoCzr7Basn+b carlo@pc-wsl"
    ];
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
              sharedModules = [ plasma-manager.homeModules.plasma-manager ];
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
              sharedModules = [ plasma-manager.homeModules.plasma-manager ];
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

      pi-bootstrap = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
          (_: {
            sdImage.compressImage = false;
            networking.hostName = "pi-bootstrap";
            services.openssh = {
              enable = true;
              settings = {
                PasswordAuthentication = false;
                PermitRootLogin = "no";
              };
            };
            users.users.carlo = {
              isNormalUser = true;
              extraGroups = [ "wheel" ];
              openssh.authorizedKeys.keys = adminPubKeys;
            };
            security.sudo.wheelNeedsPassword = false;
            system.stateVersion = "26.11";
          })
        ];
      };

      pi = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit adminPubKeys inputs; };
        modules = [
          sops-nix.nixosModules.sops
          ./pi/hosts/pi/configuration.nix
          ./pi/modules/memory.nix
          ./pi/modules/wol.nix
          ./pi/modules/hermes.nix
          ./pi/modules/antigravity.nix
          ./pi/modules/watchdogs.nix
          ./pi/modules/comms.nix
          digest-board.nixosModules.default
          jobsearch-serve.nixosModules.default
          govee-lights.nixosModules.default
          ./pi/modules/govee-lights.nix
          llm-arbiter.nixosModules.default
          ./pi/modules/llm-arbiter.nix
          ./pi/modules/genealogy-monitor.nix
        ];
      };
    };
  };
}
