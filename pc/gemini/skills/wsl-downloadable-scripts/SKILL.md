---
name: wsl-downloadable-scripts
description: Format downloadable bash/shell scripts for WSL so they run cleanly from the user's home directory without extra flags or wrapper commands. Use whenever the user asks for a downloadable script, bash script file, shell script to run in WSL, or a command to paste into their WSL terminal to execute a downloaded script.
---
# WSL Downloadable Scripts

Format downloadable bash scripts and their companion WSL run commands so the user can save the file in their home directory (`~`) and run it from any working directory with a simple one-liner.

## When to Use

- The user asks for a bash or shell script as a downloadable file.
- The user asks for a script plus a command to paste into their WSL terminal.
- The user wants a script that operates on a specific repository or project directory without manually changing directories first.

## Steps

1. Name the script using lowercase words separated by underscores (for example, `my_repo_task.sh`) so the downloaded filename stem is predictable. **Never reuse a script filename**—when revising, iterating on, or issuing a follow-up script in a conversation, always pick a distinct filename (for example, adding `_v2`, `_v3`, or a more specific suffix) so downloads never collide with or overwrite an earlier file in `~`.
2. Start the script with `#!/usr/bin/env bash` and `set -euo pipefail`.
3. Add `cd "$HOME/<target-repo-dir>"` (or the relevant target project directory) near the top of the script whenever the script operates on a specific repo or project. This allows the user to run the script from any directory in WSL.
4. Validate the script with `bash -n` (and `shellcheck` when available) before presenting it. If the script contains embedded `python3 - << 'EOF'` blocks, extract and run `py_compile` on every embedded Python block before delivery.
5. Save and present the script file for download.
6. Provide a plain, single-line run command assuming the user saved the file in `~`, using `.bash` when the script is presented via Canvas (Canvas exports downloaded `.sh` files as `.bash`):

```bash
bash ~/<script_name_with_underscores>.bash
```

## Gotchas

- **Never interpolate embedded Python/script heredocs inside an outer Python f-string:** An outer `f"""..."""` silently interprets `\n` and escaped quotes inside the embedded heredoc, causing runtime `SyntaxError` on WSL. Read embedded files verbatim or concatenate plain strings, and always extract + `py_compile` every embedded Python block in the final generated `.sh` before presenting it.
- **Respect Ruff bandit (`S`) rules in generated Python files/tests:** Never emit `os.chmod(..., 0o755)` on temporary test fixtures (`S103`); use `0o700` for owner-only temp executables.
- **Never pipe stdout into a heredoc-driven interpreter (`cmd | python3 - << 'PY'`):** The heredoc overrides stdin, causing the upstream command to fail with `SIGPIPE` (exit `141`) under `set -euo pipefail`. Capture upstream output into a `mktemp` file (cleaned up via `trap`) and pass the file path as an argument instead.
- **Never pass space-containing values as unescaped positional args across `ssh host bash -s -- "$VAR"`:** The remote shell re-splits `$VAR` on whitespace (for example, `"2026-12-09 02:23:18 UTC"` becomes `$1="2026-12-09"`), silently breaking `journalctl --since` or similar filters. Use whitespace-free ISO-8601/epoch formats (`date -u '+%Y-%m-%dT%H:%M:%SZ'` or `@$(date +%s)`) or shell-escape with `printf '%q'`.
- Never reuse a previous script filename across revisions or follow-ups; overwriting the same filename causes browser download collisions (`file (1).bash`) or stale-file confusion in `~`.
- Avoid hyphens in filenames (use underscores) so the saved filename is consistent.
- Canvas exports downloaded `.sh` shell scripts with a `.bash` extension; match the run command to `.bash` whenever `show_file` opens the script in Canvas (`is_canvas: true`), and only use `.sh` when delivered as a raw `.sh` file chip (`is_canvas: false`).
- Keep the run command simple (`bash ~/...bash`). Do not wrap it in `wslpath`, `cmd.exe`, or `Downloads`-folder lookup logic, since the user saves scripts directly in their WSL home directory.
- Always use Unix LF line endings when writing the script file.
