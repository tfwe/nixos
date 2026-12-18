{
  lib,
  ...
}: {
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

  # Ubuntu WSL2 currently runs tailscaled on the shared WSL2 network namespace.
  services.tailscale.enable = lib.mkForce false;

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
