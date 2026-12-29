#!/usr/bin/env python3
"""Deterministic Nix-eval and structural invariant ratchets for tfwe/nixos (pi/)."""

import json
import os
import pathlib
import subprocess
import unittest

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
NIX_EXPR = REPO_ROOT / "pi" / "tests" / "nix-invariants.nix"


def eval_pi_invariants() -> dict:
    expr = (
        f"let f = builtins.getFlake (toString {REPO_ROOT}); "
        f"in (import {NIX_EXPR}) f.nixosConfigurations.pi.config"
    )
    proc = subprocess.run(
        ["nix", "eval", "--no-write-lock-file", "--impure", "--json", "--expr", expr],
        cwd=str(REPO_ROOT),
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        err = proc.stderr.strip()
        if os.environ.get("CI") == "true" and "HTTP error 404" in err and "github.com/repos/tfwe/" in err:
            raise unittest.SkipTest(
                "Skipping Pi nix eval in GitHub Actions CI: private tfwe/* flake input unavailable with default GITHUB_TOKEN (full Nix eval runs locally on pc)."
            )
        raise RuntimeError(f"nix eval failed (rc={proc.returncode}):\n{err}")
    return json.loads(proc.stdout)


class PiStaticInvariantsTest(unittest.TestCase):
    """Fast structural invariants that always run in both GitHub Actions CI and locally."""

    def test_a01_skills_core_points_to_tfwe_nixos(self) -> None:
        triage = (
            REPO_ROOT / "pi" / "skills-core" / "pi-nixos-issue-triage" / "SKILL.md"
        ).read_text(encoding="utf-8")
        self.assertIn("tfwe/nixos", triage)
        self.assertIn("ssh wsl-carlo", triage)
        self.assertNotIn("wsl-run staged-run", triage)

    def test_a11_antigravity_turbo_settings_declared(self) -> None:
        agy_nix = (REPO_ROOT / "pi" / "modules" / "antigravity.nix").read_text(encoding="utf-8")
        self.assertIn('"toolPermission":"always-proceed"', agy_nix)
        self.assertIn('"enableTerminalSandbox":False', agy_nix)

    def test_a12_hermes_defaults_to_llm_arbiter(self) -> None:
        hermes_nix = (REPO_ROOT / "pi" / "modules" / "hermes.nix").read_text(encoding="utf-8")
        self.assertIn("llm-arbiter", hermes_nix)
        self.assertIn("127.0.0.1:8081/v1", hermes_nix)


class PiNixEvalInvariantsTest(unittest.TestCase):
    """Full Nix-evaluated Pi invariants (runs unconditionally on pc; skips in CI only on private input 404)."""

    @classmethod
    def setUpClass(cls) -> None:
        cls.inv = eval_pi_invariants()

    def test_a02_extlinux_bootloader(self) -> None:
        self.assertTrue(self.inv["extlinux"], "A-02: generic-extlinux-compatible must stay enabled")

    def test_a03_trusted_users(self) -> None:
        trusted = set(self.inv["trustedUsers"])
        self.assertIn("root", trusted)
        self.assertIn("@wheel", trusted, "A-03: @wheel must be in nix.settings.trusted-users")

    def test_a04_usb_reset_no_default_deps(self) -> None:
        self.assertIs(
            self.inv["usbResetDefaultDeps"],
            False,
            "A-04: rtl9210-usb-reset must set DefaultDependencies = false",
        )

    def test_a05_ssd_mount_safety(self) -> None:
        self.assertIs(self.inv["ssdAutoFormat"], False, "A-05: /mnt/ssd autoFormat must stay false")
        self.assertIn("nofail", self.inv["ssdOptions"], "A-05: /mnt/ssd must include nofail")

    def test_a06_sd_wear_mitigation(self) -> None:
        root_opts = self.inv["rootOptions"]
        self.assertIn("noatime", root_opts)
        self.assertIn("commit=60", root_opts)
        self.assertTrue(self.inv["tmpUseTmpfs"])
        self.assertEqual(self.inv["journalStorage"], "volatile")

    def test_a07_supermemory_hardening(self) -> None:
        self.assertTrue(self.inv["nixLd"], "A-07: programs.nix-ld must stay enabled")
        self.assertEqual(self.inv["supermemoryLimitCore"], 0)
        self.assertTrue(self.inv["supermemoryIOAcct"])
        self.assertEqual(self.inv["supermemoryIOWrite"], "/mnt/ssd 2M")
        self.assertTrue(
            any(p.endswith(":/etc/machine-id") for p in self.inv["supermemoryBindRO"]),
            "A-07: legacy /etc/machine-id BindReadOnlyPaths must remain mounted",
        )

    def test_a08_samba_tailnet_only(self) -> None:
        self.assertIs(self.inv["sambaOpenFirewall"], False)
        hosts_allow = str(self.inv["sambaHostsAllow"]).split()
        self.assertEqual(
            set(hosts_allow),
            {"100.64.0.0/10", "127.0.0.1"},
            f"A-08: samba hosts allow must stay restricted to tailnet + localhost, got {hosts_allow}",
        )

    def test_a09_govee_bluetooth_ordering(self) -> None:
        self.assertIn("bluetooth.service", self.inv["goveeAfter"])
        self.assertIn("bluetooth.service", self.inv["goveeWants"])

    def test_a10_mcp_oauth_state_dirs(self) -> None:
        self.assertEqual(self.inv["smMcpStateDir"], "supermemory-mcp-http")
        self.assertEqual(self.inv["sweMcpStateDir"], "wsl-swe-mcp-http")

    def test_a11_antigravity_service_enabled(self) -> None:
        self.assertTrue(self.inv["agyEnable"])


if __name__ == "__main__":
    unittest.main()
