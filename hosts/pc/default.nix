{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ../../modules/core
    ../../modules/desktop/plasma.nix
    ../../modules/desktop/audio.nix
    ../../modules/desktop/gaming.nix
  ];

  networking.hostName = "pc";
  nixpkgs.config.cudaSupport = true;

  # Desktop NVIDIA (no Optimus offload)
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    nvidia = {
      open = false;
      modesetting.enable = true;
      nvidiaSettings = true;
    };
    opentabletdriver = {
      enable = true;
      daemon.enable = true;
    };
  };

  # Bootloader (Secure Boot via Lanzaboote)
  boot = {
    loader = {
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
      systemd-boot.enable = lib.mkForce false;
    };
    lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      configurationLimit = 5;
    };
    tmp = {
      useTmpfs = true;
      cleanOnBoot = true;
    };
    kernelModules = [
      "coretemp"
      "nct6775"
    ];
    blacklistedKernelModules = [ "nouveau" ];
    supportedFilesystems = [ "ntfs" ];
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 64 * 1024;
    }
  ];

  virtualisation.virtualbox.host.enable = true;
  services = {
    printing.enable = true;
    joycond.enable = true;
  };
  programs.fuse.userAllowOther = true;

  users.users.carlo.extraGroups = [
    "dialout"
    "adbusers"
  ];

  environment.systemPackages = with pkgs; [
    cachix
    gparted
    lm_sensors
    sbctl
    wineWow64Packages.stable
    winetricks
  ];

  system.stateVersion = "23.05";
}
