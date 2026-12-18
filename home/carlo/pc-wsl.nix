{
  imports = [
    ./core.nix
    ./neovim.nix
  ];

  home = {
    username = "carlo";
    homeDirectory = "/home/carlo";
    stateVersion = "26.11";
  };

  systemd.user.startServices = "sd-switch";
}
