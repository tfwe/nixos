cfg:
{
  trustedUsers = cfg.nix.settings.trusted-users;
  nixLd = cfg.programs.nix-ld.enable;
  extlinux = cfg.boot.loader.generic-extlinux-compatible.enable;

  ssdAutoFormat = cfg.fileSystems."/mnt/ssd".autoFormat;
  ssdOptions = cfg.fileSystems."/mnt/ssd".options;
  rootOptions = cfg.fileSystems."/".options;
  tmpUseTmpfs = cfg.boot.tmp.useTmpfs;
  journalStorage = cfg.services.journald.settings.Journal.Storage or null;

  usbResetDefaultDeps = cfg.systemd.services."rtl9210-usb-reset".unitConfig.DefaultDependencies or null;

  sambaOpenFirewall = cfg.services.samba.openFirewall;
  sambaHostsAllow = cfg.services.samba.settings.global."hosts allow" or null;

  supermemoryLimitCore = cfg.systemd.services.supermemory.serviceConfig.LimitCORE or null;
  supermemoryIOAcct = cfg.systemd.services.supermemory.serviceConfig.IOAccounting or null;
  supermemoryIOWrite = cfg.systemd.services.supermemory.serviceConfig.IOWriteBandwidthMax or null;
  supermemoryBindRO = cfg.systemd.services.supermemory.serviceConfig.BindReadOnlyPaths or [ ];

  goveeAfter = cfg.systemd.services."govee-lights".after or [ ];
  goveeWants = cfg.systemd.services."govee-lights".wants or [ ];

  smMcpStateDir = cfg.systemd.services."supermemory-mcp-http".serviceConfig.StateDirectory or null;
  sweMcpStateDir = cfg.systemd.services."wsl-swe-mcp-http".serviceConfig.StateDirectory or null;

  agyEnable = cfg.systemd.services."antigravity-remote-control".enable or false;
}
