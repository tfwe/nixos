{ config, pkgs, ... }:

{
  sops.templates."genealogy-monitor.env" = {
    owner = "carlo";
    group = "users";
    mode = "0400";
    content = ''
      GENEALOGY_MONITOR_HOST=${config.sops.placeholder.pi_tailscale_ip}
      GENEALOGY_MONITOR_PORT=8787
      GENEALOGY_MONITOR_STATE_DIR=/var/lib/genealogy-monitor
      HERMES_STATE_DIR=/home/carlo/.hermes/state
    '';
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/genealogy-monitor 0750 carlo users -"
    "d /var/lib/genealogy-monitor/workspaces 0750 carlo users -"
    "d /var/lib/genealogy-monitor/state 0750 carlo users -"
  ];

  systemd.services.genealogy-monitor = {
    description = "Zero-PII Genealogy Pipeline & agy-run Phone Monitor (tailnet-only)";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" "tailscaled.service" ];
    wants = [ "network-online.target" "tailscaled.service" ];
    serviceConfig = {
      Type = "simple";
      User = "carlo";
      Group = "users";
      EnvironmentFile = config.sops.templates."genealogy-monitor.env".path;
      ExecStart = "${pkgs.python3}/bin/python3 ${../scripts/genealogy-monitor.py}";
      Restart = "always";
      RestartSec = "5s";
      MemoryMax = "128M";
      NoNewPrivileges = true;
      PrivateTmp = true;
    };
  };
}
