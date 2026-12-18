{
  inputs,
  lib,
  modulesPath,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  diskoPkg = inputs.disko.packages.${system}.disko;
  installXps = pkgs.writeShellApplication {
    name = "install-xps";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      diskoPkg
      git
      gptfdisk
      iputils
      networkmanager
      nvme-cli
      parted
      pciutils
      util-linux
    ];
    text = builtins.readFile ./install-xps.sh;
  };
in {
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix"
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  networking = {
    hostName = "xps-installer";
    networkmanager.enable = true;
    wireless.enable = lib.mkForce false;
  };

  isoImage = {
    squashfsCompression = "zstd";
    makeEfiBootable = true;
    makeUsbBootable = true;
  };

  environment.etc."nixos-fleet".source = inputs.self;

  users.motd = lib.mkForce ''

    Dell XPS 15 7590 NixOS Installer
    --------------------------------
    To partition, install, and configure user 'carlo', run:
      sudo install-xps

  '';

  environment.systemPackages = with pkgs; [
    diskoPkg
    git
    gptfdisk
    installXps
    networkmanager
    nvme-cli
    parted
    pciutils
  ];
}
