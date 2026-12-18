{
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  programs.ssh.startAgent = true;

  users.users.carlo.openssh.authorizedKeys.keys = (import ../../lib/keys.nix).carlo;
}
