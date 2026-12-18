{ pkgs, ... }: {
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  programs.xwayland.enable = true;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  hardware.bluetooth.enable = true;

  # Keep user services (e.g. hermes-agent) running after logout.
  users.users.carlo.linger = true;

  fonts = {
    packages = with pkgs; [
      nerd-fonts.agave
      roboto
    ];
    fontconfig.defaultFonts = {
      monospace = [ "Agave Nerd Font Mono" ];
      sansSerif = [ "Roboto" ];
      serif = [ "Roboto" ];
    };
  };
}
