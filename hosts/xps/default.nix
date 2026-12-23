{ config, lib, ... }: {
  imports = [
    ../../modules/core
    ../../modules/desktop/plasma.nix
    ../../modules/desktop/audio.nix
    ../../modules/desktop/gaming.nix
    ../../modules/hardware/nvidia-optimus.nix
  ];

  networking.hostName = "xps";

  sops = {
    defaultSopsFile = ../../secrets/xps.yaml;
    secrets = {
      ssh_host_pc = {};
      ssh_host_pc_win = {};
      ssh_host_pi = {};
      ssh_host_hermes = {};
      ssh_host_hermes_lan = {};
      ssh_host_xps = {};
    };
    templates."ssh-hosts.conf" = {
      owner = "carlo";
      mode = "0400";
      content = 
        "Host pc\n" +
        "  HostName " + config.sops.placeholder.ssh_host_pc + "\n" +
        "  Port 2222\n" +
        "  User carlo\n" +
        "  IdentityFile ~/.ssh/id_ed25519\n" +
        "  IdentitiesOnly yes\n" +
        "\n" +
        "Host pc-win\n" +
        "  HostName " + config.sops.placeholder.ssh_host_pc_win + "\n" +
        "  User Carlo\n" +
        "  IdentityFile ~/.ssh/id_ed25519\n" +
        "  IdentitiesOnly yes\n" +
        "\n" +
        "Host pi\n" +
        "  HostName " + config.sops.placeholder.ssh_host_pi + "\n" +
        "  User carlo\n" +
        "  IdentityFile ~/.ssh/id_ed25519\n" +
        "  IdentitiesOnly yes\n" +
        "\n" +
        "Host hermes\n" +
        "  HostName " + config.sops.placeholder.ssh_host_hermes + "\n" +
        "  User carlo\n" +
        "  IdentityFile ~/.ssh/id_ed25519\n" +
        "  IdentitiesOnly yes\n" +
        "\n" +
        "Host hermes-lan\n" +
        "  HostName " + config.sops.placeholder.ssh_host_hermes_lan + "\n" +
        "  User carlo\n" +
        "  IdentityFile ~/.ssh/id_ed25519\n" +
        "  IdentitiesOnly yes\n" +
        "\n" +
        "Host xps\n" +
        "  HostName " + config.sops.placeholder.ssh_host_xps + "\n" +
        "  User carlo\n" +
        "  IdentityFile ~/.ssh/id_ed25519\n" +
        "  IdentitiesOnly yes\n";
    };
  };

  nixpkgs = {
    hostPlatform = lib.mkDefault "x86_64-linux";
    config.cudaSupport = false;
  };

  # Boot & Hardware (Dell XPS 15 7590, 500 GB NVMe)
  boot = {
    initrd.availableKernelModules = [
      "xhci_pci"
      "ahci"
      "nvme"
      "usb_storage"
      "sd_mod"
      "rtsx_pci_sdmmc"
    ];
    kernelModules = [ "kvm-intel" ];
    loader = {
      timeout = 5;
      systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
    };
    tmp = {
      useTmpfs = false;
      cleanOnBoot = true;
    };
  };

  # Dual-boot with Windows: keep hardware RTC in local time
  time.hardwareClockInLocalTime = true;

  hardware.enableRedistributableFirmware = lib.mkDefault true;
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  # 8 GB RAM tuning
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "zstd";
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 8 * 1024;
    }
  ];

  services = {
    power-profiles-daemon.enable = true;
    thermald.enable = true;
    fstrim.enable = true;
  };

  programs.fuse.userAllowOther = true;

  system.stateVersion = "26.11";
}
