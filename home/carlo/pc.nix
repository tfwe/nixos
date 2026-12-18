{ pkgs, ... }: {
  imports = [
    ./core.nix
    ./neovim.nix
    ./desktop.nix
    ./plasma-pc.nix
  ];

  programs.neovim = {
    withRuby = false;
    withPython3 = false;
  };

  home = {
    username = "carlo";
    homeDirectory = "/home/carlo";
    stateVersion = "23.05";
    packages = with pkgs; [
      audacity
      chromium
      devenv
      dolphin-emu
      easyeffects
      gimp
      obs-studio
      prismlauncher
      spotify
    ];
  };

  systemd.user.startServices = "sd-switch";
}
