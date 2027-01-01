import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
SCRIPT = REPO_ROOT / "scripts" / "agent-code-run"


class AgentCodeRunQwen4Tests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.origin = self.root / "origin.git"
        self.repo = self.root / "repo"
        self.bin_dir = self.root / "bin"
        self.fake_home = self.root / "home"
        self.bin_dir.mkdir()
        self.fake_home.mkdir()
        self.gh_log = self.root / "gh.log"
        self.bus_log = self.root / "bus.log"
        self.staged_log = self.root / "staged.log"

        subprocess.run(["git", "init", "--bare", "-b", "main", str(self.origin)], check=True, capture_output=True)
        subprocess.run(["git", "clone", str(self.origin), str(self.repo)], check=True, capture_output=True)
        subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "config", "user.name", "Test User"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("v1\n", encoding="utf-8")
        (self.repo / "other.txt").write_text("keep\n", encoding="utf-8")
        subprocess.run(["git", "add", "-A"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "commit", "-m", "init"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "push", "-u", "origin", "main"], cwd=self.repo, check=True, capture_output=True)

        self._write_exe("agy", "#!/usr/bin/env bash\nif [[ \"$1\" == \"models\" ]]; then\n  echo \"gemini-4-neon-medium\"\n  echo \"gemini-4-neon-high\"\n  exit 0\nfi\nexit 0\n")
        self._write_exe("agent-bus", f"#!/usr/bin/env bash\necho \"$*\" >> {self.bus_log}\nexit 0\n")
        self._write_exe("gh", f"#!/usr/bin/env bash\necho \"$*\" >> {self.gh_log}\nif [[ \"$1\" == \"pr\" && \"$2\" == \"view\" ]]; then exit 1; fi\nif [[ \"$1\" == \"pr\" && \"$2\" == \"create\" ]]; then echo \"https://github.com/tfwe/test/pull/1\"; exit 0; fi\nexit 0\n")
        self._write_exe("staged-coder", f"#!/usr/bin/env bash\nset -euo pipefail\necho \"$*\" >> {self.staged_log}\nTARGET=\"${{STUB_EDIT_FILE:-allowed.txt}}\"\necho \"edited\" >> \"$TARGET\"\ngit add -A\ngit commit --no-verify -m \"staged-coder stage4 commit\" >/dev/null\nexit 0\n")

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _write_exe(self, name: str, content: str) -> Path:
        p = self.bin_dir / name
        p.write_text(content, encoding="utf-8")
        p.chmod(p.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
        return p

    def _run(self, args: list[str], extra_env: dict[str, str] | None = None) -> subprocess.CompletedProcess:
        env = os.environ.copy()
        env["PATH"] = f"{self.bin_dir}:{env.get('PATH', '')}"
        env["HOME"] = str(self.fake_home)
        env["AGY_RUN_AGY"] = str(self.bin_dir / "agy")
        if extra_env:
            env.update(extra_env)
        task_file = self.root / "task.md"
        task_file.write_text("TASK: test\n", encoding="utf-8")
        cmd = [str(SCRIPT), "--from", "gemini", "--repo", str(self.repo), "--backend", "qwen4", "--tier", "local", "--files", "allowed.txt", "--title", "feat: stubbed qwen4 test", "--task-file", str(task_file), *args]
        return subprocess.run(cmd, env=env, capture_output=True, text=True)

    def test_qwen4_dry_run_preserves_head_and_leaves_changes_unstaged(self) -> None:
        base_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        res = self._run(["--branch", "feat/dry-run", "--dry-run"])
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)
        after_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        self.assertEqual(after_head, base_head)
        status = subprocess.check_output(["git", "status", "--porcelain"], cwd=self.repo, text=True)
        self.assertIn(" M allowed.txt", status)
        staged_args = self.staged_log.read_text(encoding="utf-8")
        self.assertIn("--no-pr", staged_args)
        self.assertNotIn("--dry-run", staged_args)
        self.assertFalse(self.gh_log.exists())
        self.assertTrue(self.bus_log.exists())

    def test_qwen4_normal_run_commits_pushes_and_creates_draft_pr(self) -> None:
        base_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        res = self._run(["--branch", "feat/normal-run"])
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)
        after_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        self.assertNotEqual(after_head, base_head)
        msg = subprocess.check_output(["git", "log", "-1", "--pretty=%s"], cwd=self.repo, text=True).strip()
        self.assertEqual(msg, "feat: stubbed qwen4 test")
        staged_args = self.staged_log.read_text(encoding="utf-8")
        self.assertIn("--no-pr", staged_args)
        self.assertNotIn("--dry-run", staged_args)
        self.assertTrue(self.gh_log.exists())
        self.assertIn("pr create --draft", self.gh_log.read_text(encoding="utf-8"))
        self.assertTrue(self.bus_log.exists())

    def test_qwen4_enforces_files_scope_gate_after_stage4_reset(self) -> None:
        base_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        res = self._run(["--branch", "feat/scope-fail"], extra_env={"STUB_EDIT_FILE": "other.txt"})
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("outside --files scope", res.stderr)
        after_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        self.assertEqual(after_head, base_head)
        self.assertFalse(self.gh_log.exists())

    def test_qwen4_reuse_branch_refuses_unpushed_local_commits(self) -> None:
        subprocess.run(["git", "checkout", "-b", "feat/unpushed"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("local-commit\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "local wip"], cwd=self.repo, check=True, capture_output=True)
        res = self._run(["--branch", "feat/unpushed", "--reuse-branch"])
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("requires origin/feat/unpushed to be pushed first", res.stderr)

    def test_qwen4_reuse_branch_refuses_unpushed_commits_on_pushed_branch(self) -> None:
        subprocess.run(["git", "checkout", "-b", "feat/pushed-ahead"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("pushed-commit\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "pushed"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "push", "-u", "origin", "feat/pushed-ahead"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("unpushed-commit\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "unpushed"], cwd=self.repo, check=True, capture_output=True)
        res = self._run(["--branch", "feat/pushed-ahead", "--reuse-branch"])
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("requires local HEAD to match origin/feat/pushed-ahead", res.stderr)

    def test_qwen4_reuse_branch_refuses_branch_behind_origin_main(self) -> None:
        subprocess.run(["git", "checkout", "-b", "feat/behind-main"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("branch-commit\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "branch"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "push", "-u", "origin", "feat/behind-main"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "checkout", "main"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "other.txt").write_text("main-advanced\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "advance main"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "push", "origin", "main"], cwd=self.repo, check=True, capture_output=True)
        res = self._run(["--branch", "feat/behind-main", "--reuse-branch"])
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("requires feat/behind-main to include origin/main first", res.stderr)

    def test_qwen4_reuse_branch_happy_path_preserves_prior_commits(self) -> None:
        subprocess.run(["git", "checkout", "-b", "feat/reuse-ok"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("prior-commit\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "prior feature commit"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "push", "-u", "origin", "feat/reuse-ok"], cwd=self.repo, check=True, capture_output=True)
        prior_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=self.repo, text=True).strip()
        res = self._run(["--branch", "feat/reuse-ok", "--reuse-branch"])
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)
        parent_head = subprocess.check_output(["git", "rev-parse", "HEAD^"], cwd=self.repo, text=True).strip()
        self.assertEqual(parent_head, prior_head)

    def test_qwen4_refuses_existing_remote_branch_without_reuse_branch(self) -> None:
        subprocess.run(["git", "checkout", "-b", "feat/remote-exists"], cwd=self.repo, check=True, capture_output=True)
        (self.repo / "allowed.txt").write_text("remote-commit\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-am", "remote"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "push", "-u", "origin", "feat/remote-exists"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "checkout", "main"], cwd=self.repo, check=True, capture_output=True)
        subprocess.run(["git", "branch", "-D", "feat/remote-exists"], cwd=self.repo, check=True, capture_output=True)
        res = self._run(["--branch", "feat/remote-exists"])
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("remote branch origin/feat/remote-exists already exists", res.stderr)


if __name__ == "__main__":
    unittest.main()
