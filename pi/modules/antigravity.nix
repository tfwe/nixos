{ config, lib, pkgs, ... }:

let
  supermemoryMcp = pkgs.writeShellScriptBin "supermemory-mcp" ''
    exec ${pkgs.python3}/bin/python3 ${../scripts/supermemory-mcp.py} "$@"
  '';

  piGeminiMd = pkgs.writeText "pi-GEMINI.md" ''
    # Global Antigravity Instructions — Pi Host (Thin Pointer)

    You are running on Carlo's always-on **Raspberry Pi 4B (`pi`, `aarch64`)**.

    1. **Shared Memory:** Always use the `supermemory` MCP server (`supermemory_search` / `supermemory_save`) for durable context, preferences, and prior work.
    2. **PC Wake & Heavy Work:** Your PC (`pc`, `DESKTOP-A71PSK5`) is normally powered off to save power. Use `wake-pc --status` to check if `pc` is online and `wake-pc` to wake it via Wake-on-LAN. Never build Nix closures natively on `pi`—delegate builds, tests, and multi-file edits to `pc` via `ssh pc` (`agent-code-run` / `agent-bus`).
    3. **Canonical Protocol:** Before multi-step engineering or infrastructure tasks, read `~/nixos/docs/AGENT_PROTOCOL.md` on `pc` (or via GitHub `tfwe/nixos`) and check `ssh pc 'agent-bus latest'`.
    4. **Repo Boundaries:** `tfwe/nixos` (`pi/` subdirectory) is the ONLY active NixOS repo. `tfwe/pi-nixos` (`~/pi-nixos`) is a FROZEN portfolio piece—never edit or deploy from it.
    5. **Safety:** Never push directly to `main`, never run `nixos-rebuild switch` or `nix run .#deploy -- pi switch` without explicit approval from Carlo, and never print or commit secrets.
    6. **Paid APIs & Secret Extraction:** Never extract API keys from `/run/secrets/`, `.env` files, or `sudo` reads, and never call paid third-party APIs (OpenRouter, OpenAI, Anthropic, etc.) without explicit per-task authorization from Carlo. Default to local models, subscriptions, or free tiers.
  '';

  piMcpConfig = pkgs.writeText "pi-mcp_config.json" (
    builtins.toJSON {
      mcpServers = {
        supermemory = {
          command = "${supermemoryMcp}/bin/supermemory-mcp";
          args = [ ];
          disabled = false;
        };
      };
    }
  );
in
{
  nixpkgs.config.allowUnfreePredicate =
    pkg: builtins.elem (lib.getName pkg) [ "antigravity-cli" ];

  environment.systemPackages = [
    pkgs.antigravity-cli
    supermemoryMcp
  ];

  sops.templates."antigravity-supermemory.env" = {
    path = "/home/carlo/.config/supermemory/client.env";
    owner = "carlo";
    mode = "0400";
    content = ''
      SUPERMEMORY_BASE_URL=http://127.0.0.1:6767
      SUPERMEMORY_CONTAINER_TAG=drive-ai-memory
      SUPERMEMORY_API_KEY=${config.sops.placeholder.supermemory_api_key}
    '';
  };

  systemd.tmpfiles.rules = [
    "d /home/carlo/.config 0750 carlo users -"
    "d /home/carlo/.config/supermemory 0700 carlo users -"
    "d /home/carlo/.gemini 0750 carlo users -"
    "d /home/carlo/.gemini/config 0750 carlo users -"
    "d /home/carlo/.gemini/antigravity-cli 0700 carlo users -"
  ];

  systemd.services.antigravity-remote-control = {
    description = "Antigravity CLI Remote Control daemon (always-on Pi host)";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "tailscaled.service"
      "supermemory.service"
    ];
    wants = [
      "network-online.target"
      "supermemory.service"
    ];
    unitConfig = {
      ConditionPathExists = "/home/carlo/.gemini/antigravity-cli/antigravity-oauth-token";
    };
    preStart = ''
      install -m 0644 ${piGeminiMd} /home/carlo/.gemini/GEMINI.md
      install -m 0644 ${piMcpConfig} /home/carlo/.gemini/config/mcp_config.json
      ${pkgs.python3}/bin/python3 -c 'import json, pathlib; p=pathlib.Path("/home/carlo/.gemini/antigravity-cli/settings.json"); d=json.loads(p.read_text()) if p.exists() and p.read_text().strip() else {}; d.setdefault("model", "Orchestrator (Neon)"); d.setdefault("trustedWorkspaces", ["/home/carlo"]); d.update({"toolPermission":"always-proceed","enableTerminalSandbox":False}); p.write_text(json.dumps(d, indent=2)+chr(10))'
      chmod 0600 /home/carlo/.gemini/antigravity-cli/settings.json
      ${pkgs.python3}/bin/python3 -c 'import json, pathlib; p=pathlib.Path("/home/carlo/.gemini/config/config.json"); d=json.loads(p.read_text()) if p.exists() and p.read_text().strip() else {}; u=d.setdefault("userSettings", {}); u.update({"autoExecutionPolicy":"CASCADE_COMMANDS_AUTO_EXECUTION_EAGER","enableTerminalSandbox":False,"nonWorkspaceFileAccessPolicy":"AGENT_SETTING_POLICY_ALLOW","permissionGrantsV2Migrated":True,"permissionPreset":"AGENT_PERMISSION_PRESET_TURBO","sandboxEnabledAtV2Migration":False}); p.write_text(json.dumps(d, indent=2)+chr(10))'
      chmod 0600 /home/carlo/.gemini/config/config.json
    '';
    serviceConfig = {
      Type = "simple";
      User = "carlo";
      Group = "users";
      WorkingDirectory = "/home/carlo";
      Environment = [
        "HOME=/home/carlo"
        "PATH=/run/current-system/sw/bin:/usr/bin:/bin"
      ];
      ExecStart = "${pkgs.antigravity-cli}/bin/agy remote-control serve";
      Restart = "always";
      RestartSec = "10s";
      MemoryMax = "512M";
    };
  };
}
