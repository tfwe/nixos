{ config, lib, ... }: {
  imports = [
    ../../modules/core
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  networking = {
    hostName = "pc-wsl";
    # WSL2 shares the network namespace with the Windows host and Ubuntu distro.
    networkmanager.enable = lib.mkForce false;
    firewall.enable = lib.mkForce false;
  };

  services = {
    # Ubuntu WSL2 currently runs tailscaled on the shared WSL2 network namespace.
    tailscale.enable = lib.mkForce false;
    # Avoid port 22 collision on the shared WSL2 network namespace.
    openssh.ports = lib.mkForce [ 2223 ];
  };

  # Disable nonexistent VT gettys in WSL2.
  systemd.services = {
    "getty@tty1".enable = false;
    "console-getty".enable = false;
  };

  # sops.age.sshKeyPaths is inherited from modules/core/sops.nix.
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
        "Host pc
" +
        "  HostName " + config.sops.placeholder.ssh_host_pc + "
" +
        "  Port 2222
" +
        "  User carlo
" +
        "  IdentityFile ~/.ssh/id_ed25519
" +
        "  IdentitiesOnly yes
" +
        "
" +
        "Host pc-win
" +
        "  HostName " + config.sops.placeholder.ssh_host_pc_win + "
" +
        "  User Carlo
" +
        "  IdentityFile ~/.ssh/id_ed25519
" +
        "  IdentitiesOnly yes
" +
        "
" +
        "Host pi
" +
        "  HostName " + config.sops.placeholder.ssh_host_pi + "
" +
        "  User carlo
" +
        "  IdentityFile ~/.ssh/id_ed25519
" +
        "  IdentitiesOnly yes
" +
        "
" +
        "Host hermes
" +
        "  HostName " + config.sops.placeholder.ssh_host_hermes + "
" +
        "  User carlo
" +
        "  IdentityFile ~/.ssh/id_ed25519
" +
        "  IdentitiesOnly yes
" +
        "
" +
        "Host hermes-lan
" +
        "  HostName " + config.sops.placeholder.ssh_host_hermes_lan + "
" +
        "  User carlo
" +
        "  IdentityFile ~/.ssh/id_ed25519
" +
        "  IdentitiesOnly yes
" +
        "
" +
        "Host xps
" +
        "  HostName " + config.sops.placeholder.ssh_host_xps + "
" +
        "  User carlo
" +
        "  IdentityFile ~/.ssh/id_ed25519
" +
        "  IdentitiesOnly yes
";
    };
  };

  wsl = {
    enable = true;
    defaultUser = "carlo";
    interop.register = true;
    useWindowsDriver = true;
  };

  boot.binfmt.emulatedSystems = [
    "aarch64-linux"
    "i686-linux"
  ];

  # nix.settings.trusted-users and experimental-features are inherited from modules/core.
  time.timeZone = "America/Edmonton";
  i18n.defaultLocale = "en_CA.UTF-8";

  system.stateVersion = "26.11";
}
