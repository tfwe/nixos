{ pkgs, ... }: {
  imports = [
    ./core.nix
    ./neovim.nix
    ./desktop.nix
    ./plasma-xps.nix
  ];

  home = {
    username = "carlo";
    homeDirectory = "/home/carlo";
    stateVersion = "26.11";
    packages = with pkgs; [
      deadlock-mod-manager
      vacuum-tube
    ];
  };

  systemd.user.startServices = "sd-switch";
}
