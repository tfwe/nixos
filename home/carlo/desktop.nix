{ config, pkgs, self, ... }: let
  system = pkgs.stdenv.hostPlatform.system;
in {
  home.packages = with pkgs; [
    firefox
    kdePackages.krohnkite
    kdePackages.plasma-pa
    kdePackages.qtstyleplugin-kvantum
    keepassxc
    libreoffice
    mangohud
    numix-icon-theme-circle
    protonup-qt
    rclone
    self.packages.${system}.sweet-mars
    tailscale-systray
    vesktop
    vlc
    wl-clipboard
  ];

  programs.hermes-agent.desktop.enable = true;

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    # Untracked local env file for API keys (e.g. OPENROUTER_API_KEY=...).
    # Home Manager overwrites ~/.hermes/.env on each switch; missing files warn without failing.
    environmentFiles = [ "${config.home.homeDirectory}/.config/hermes/env" ];
  };

  systemd.user.services.rclone-gdrive = {
    Unit = {
      Description = "Mount Google Drive (gdrive:) via rclone";
      After = [ "network-online.target" ];
      Wants = [ "network-online.target" ];
      ConditionPathExists = "%h/.config/rclone/rclone.conf";
    };
    Service = {
      Type = "notify";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p %h/Drive";
      ExecStart = "${pkgs.rclone}/bin/rclone mount gdrive: %h/Drive --vfs-cache-mode writes --vfs-cache-max-age 1h --dir-cache-time 5m --poll-interval 30s";
      ExecStop = "/run/wrappers/bin/fusermount -u %h/Drive";
      Restart = "on-failure";
      RestartSec = "10s";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
