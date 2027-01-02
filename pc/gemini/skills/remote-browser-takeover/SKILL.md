---
name: remote-browser-takeover
description: Launch a remote-login Chromium session on pc (WSL2) over Tailscale noVNC so the user can manually complete passwords, 2FA, or CAPTCHAs with zero credential sharing, then hand the authenticated session over to the agent via Playwright CDP (127.0.0.1:9223). Use whenever a task requires browsing, scraping, extracting DOM/JSON, or downloading files from an authenticated website, login-gated portal, or anti-bot site on pc via swe_shell.
---
# Remote Browser Takeover

Launch a headed Chromium browser inside a virtual X11 display on `pc` (WSL2), expose it temporarily over Tailscale via noVNC for human-only login, and take over the authenticated session programmatically via Playwright CDP over loopback.

## When to Use

- The user wants you to browse, extract data from, interact with, or download files from a login-gated website (portals, genealogy sites, banking/billing dashboards, gated docs, or CAPTCHA-protected apps).
- The user wants to log in from their laptop or phone over Tailscale and hand the live browser session over to an agent on `pc`.
- A previous authenticated browser session needs to be checked, re-attached for re-authentication, or cleanly torn down.

## Security Invariants

- **Zero credential custody:** Never ask for, accept, store, log, or echo passwords, 2FA codes, recovery codes, or raw session cookies. The user always authenticates manually through noVNC.
- **Strict network binding:** CDP (`127.0.0.1:9223`) and x11vnc (`127.0.0.1:5900`) bind strictly to loopback. Only `websockify` (`6080`) binds to the Tailscale IPv4 address, and never to `0.0.0.0`.
- **Isolated profiles:** Use a named `--profile <site>` directory under `~/.local/share/remote-browser/profiles/<site>` (mode `700`) so cookies stay isolated per site and persist across sessions when desired.

## Steps

### 1. Check Status and Ensure Wrapper Is Installed

Run a single-line `swe_shell` command on `pc` to verify `remote-browser` is in `PATH` and check whether a session is already running:

```bash
command -v remote-browser && remote-browser status
```

If `remote-browser` is missing on `pc`, install the scripts from `~/nixos/pc/gemini/skills/remote-browser-takeover/scripts/` (`remote-browser.sh` and `cdp-helper.js`) into `~/remote-browser/`, mark them executable (`chmod +x`), and symlink `~/bin/remote-browser -> ~/remote-browser/remote-browser.sh`:

```bash
mkdir -p ~/remote-browser ~/bin && cp ~/nixos/pc/gemini/skills/remote-browser-takeover/scripts/{remote-browser.sh,cdp-helper.js} ~/remote-browser/ && chmod +x ~/remote-browser/remote-browser.sh ~/remote-browser/cdp-helper.js && ln -sf ~/remote-browser/remote-browser.sh ~/bin/remote-browser
```

### 2. Start the Remote-Login Session

Launch Chromium, Xvfb, openbox, x11vnc, and Tailscale-bound noVNC with a site-specific profile and target URL:

```bash
remote-browser start --profile <site-name> --url "<https://target.example.com/login>"
```

Optional flags: `--cdp-port 9223`, `--novnc-port 6080`, `--vnc-port 5900`, `--display 99`, `--resolution 1280x800`.

Verify the command prints `READY` (or `ALREADY_RUNNING` / `REATTACHED`) with the exact Tailscale `novnc=http://<TS_IP>:6080/vnc.html?autoconnect=true&resize=scale` URL and `cdp=http://127.0.0.1:9223`.

### 3. Hand Off to the User for Manual Login

Send the exact noVNC link to the user and pause cleanly:

- Tell the user to open the noVNC URL from any device on their Tailscale network.
- Ask them to complete sign-in, 2FA, or any CAPTCHA in the remote Chromium window and reply once they are logged in.
- Do not proceed with automated navigation until the user confirms login is complete (or you verify an authenticated page title/URL on an already-logged-in persistent profile).

### 4. Take Over via Playwright CDP

Once the user confirms they are logged in, optionally close the noVNC viewer immediately while keeping Chromium alive (`remote-browser stop`), then drive the authenticated session via `remote-browser cdp` over `http://127.0.0.1:9223`:

- **List open tabs:** `remote-browser cdp tabs`
- **Navigate current or new tab:** `remote-browser cdp goto "<url>" --wait networkidle` (add `--new` to open a new tab, `--tab <n>` to target a specific tab)
- **Extract visible text:** `remote-browser cdp text --tab 0 --max-chars 12000` (add `--selector "<css>"` to scope extraction)
- **Extract HTML:** `remote-browser cdp html --selector "<css>" --max-chars 16000`
- **Capture screenshot:** `remote-browser cdp screenshot /tmp/page.png --full-page`
- **Evaluate JS / extract structured JSON:** `remote-browser cdp eval "JSON.stringify(Array.from(document.querySelectorAll('a')).slice(0,20).map(a=>({t:a.textContent.trim(),h:a.href})))"`
- **Click element:** `remote-browser cdp click "<selector>"`
- **Download authenticated file:** `remote-browser cdp download "<file-url>" /tmp/output.bin`

For multi-step scraping or pagination, write a standalone `.js` script on `pc` that connects with `playwright-core` `chromium.connectOverCDP('http://127.0.0.1:9223')` and run it with `node`. Always write scripts via base64 or a single-line command so `swe_shell` never receives embedded newlines.

If the site prompts for re-authentication or a new CAPTCHA mid-task, run `remote-browser start --profile <site-name>` again (which re-attaches `x11vnc` + `websockify` without killing Chromium), send the noVNC link, and wait for the user to solve it.

### 5. Teardown

- **Keep Chromium alive, close remote viewer:** `remote-browser stop` (kills `websockify` and `x11vnc` only; recommended as soon as the user finishes logging in).
- **Full shutdown:** `remote-browser stop --all --profile <site-name>` (also terminates Chromium, `openbox`, and `Xvfb`). Always run full shutdown when the task is complete unless the user asks to keep the session open.

## Gotchas

- **Single-line `swe_shell` commands only:** Never put raw newlines or control characters inside a `swe_shell` `command` argument. Chain steps with `&&` or `;`, and transfer multi-line scripts via `base64 -d` on one line.
- **No hanging background processes:** `remote-browser.sh` detaches services with `setsid ... </dev/null >log 2>&1 &` and polls CDP readiness so `swe_shell` returns promptly. Never run `wait` at the end of a `swe_shell` launch command.
- **Playwright dependency resolution:** `cdp-helper.js` resolves `playwright-core` from `~/remote-browser/node_modules` first and falls back to `~/familysearch-helper/node_modules`.
- **Safe disconnection:** `browser.close()` on a `chromium.connectOverCDP(...)` connection closes only the CDP client socket and leaves the authenticated Chromium window running.
- **Never leak auth state:** Do not print `document.cookie`, `localStorage` tokens, or `Authorization` headers into stdout or chat output.
