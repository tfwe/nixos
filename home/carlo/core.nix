{ pkgs, ... }: {
  programs = {
    home-manager.enable = true;

    git = {
      enable = true;
      settings = {
        user = {
          name = "Carlo";
          email = "93735375+tfwe@users.noreply.github.com";
        };
        core = {
          editor = "nvim";
        };
        credential."https://github.com".helper = "!gh auth git-credential";
      };
    };

    fish.enable = true;

    hermes-agent.enable = true;

    ssh = {
      enable = true;
      enableDefaultConfig = false;
      includes = [
        "/run/secrets/rendered/ssh-hosts.conf"
        "~/.ssh/config.local"
      ]; # allow-net-id
      settings = {
        "pc" = {
          # allow-net-id          Port = 2222;
          User = "carlo";
          IdentityFile = "~/.ssh/id_ed25519";
          IdentitiesOnly = "yes";
        };
        "pc-win" = { # allow-net-id
          # allow-net-id          User = "Carlo";
          IdentityFile = "~/.ssh/id_ed25519";
          IdentitiesOnly = "yes";
        };
        "pi" = {
          # allow-net-id          User = "carlo";
          IdentityFile = "~/.ssh/id_ed25519"; # allow-net-id
          IdentitiesOnly = "yes";
        };
        "hermes" = {
          # allow-net-id          User = "carlo";
          IdentityFile = "~/.ssh/id_ed25519";
          IdentitiesOnly = "yes";
        }; # allow-net-id
        "hermes-lan" = {
          # allow-net-id          User = "carlo";
          IdentityFile = "~/.ssh/id_ed25519";
          IdentitiesOnly = "yes";
        };
        "*" = {
          ServerAliveInterval = 30; # allow-net-id
          ServerAliveCountMax = 3;
          AddKeysToAgent = "yes";
        };
      };
    };
  };

  home.packages = with pkgs; [
    age
    antigravity-cli
    btop
    fd
    fzf
    gh
    git
    jq
    python3
    ripgrep
    sops
    ssh-to-age
    tmux
    uv
  ];
}
