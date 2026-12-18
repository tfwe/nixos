{ pkgs, ... }: let
  nvchadStarter = pkgs.fetchFromGitHub {
    owner = "tfwe";
    repo = "nvchad-starter";
    rev = "59f23d053a047a0c6c555fea2fc4b7b26201e64f";
    hash = "sha256-Av0yO+tFzlQiZSIzSw5Zj9C/BDXuHpvJ6D0b1Gu2gzw=";
  };
in {
  programs.neovim = {
    enable = true;
    package = pkgs.neovim-unwrapped;
    viAlias = true;
    vimAlias = true;
    defaultEditor = true;
    extraPackages = with pkgs; [
      gcc
      gnumake
      nodejs
      python3
      unzip
      wl-clipboard
    ];
  };

  xdg.configFile.nvim = {
    source = nvchadStarter;
    recursive = true;
  };
}
