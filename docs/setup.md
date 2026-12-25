# Environment setup runbook (v2)

Work through the phases in order. Do not start a phase until the previous phase's **Verify** step
passes. `PS>` = PowerShell on Windows; `$` = bash inside WSL.

v2 (Dec 22, 2026): the unattended agent runs as Claude Code **cloud scheduled tasks**, so the PC
does not need to stay on and no always-on local agent is required. The PC is the interactive lab.

| Phase | Where | Outcome |
| --- | --- | --- |
| 0 Accounts | Browser | Subscriptions, Discord server and bot ready |
| 1 Windows base | Windows | Git, VS Code, Claude Code, gh, Ollama, Godot, Tailscale |
| 2 WSL repair and setup | Windows + WSL | Ubuntu 24.04 on WSL2 working |
| 3 Toolchain in WSL | WSL | Godot headless, gdtoolkit, task, Claude Code, gh |
| 4 GitHub wiring | GitHub | Repos, labels, ruleset, secrets, Pages, Project |
| 5 Agent automation | claude.ai + GitHub | Issue worker, daily package, reviewer, Discord notifications and channel |
| 6 Mac | Mac | Review tools |
| 7 Smoke test | Phone | One issue becomes a merged PR without touching the PC |

## Phase 0 — Accounts

- [ ] Claude Pro active (Claude Code included). Optional: ChatGPT Plus for Codex.
- [ ] Discord server `ARPG Live` (private) with text channels `#agent-diary` and `#ci-alerts`.
- [ ] One webhook per channel (Channel settings → Integrations → Webhooks); keep both URLs in the password manager.
- [ ] Discord application and bot (discord.com/developers/applications → New Application → Bot → Reset Token); keep the token in the password manager.
- [ ] In the bot settings, enable **Message Content Intent**.
- [ ] Invite the bot: OAuth2 → URL Generator → scope `bot` with View Channels, Send Messages, Send Messages in Threads, Create Public Threads, Read Message History, Attach Files, Add Reactions; open the URL and add it to `ARPG Live`.
- [ ] GitHub account `fredleal` signed in on the browser.

**Verify:** the bot appears in the server member list; a test `curl` to each webhook posts a message; Claude Pro shows in claude.ai settings.

## Phase 1 — Windows base

- [ ] Install tools (Claude Code proposes the commands; Fred approves each):

```powershell
PS> winget install --id Git.Git -e
PS> winget install --id GitHub.cli -e
PS> winget install --id Microsoft.VisualStudioCode -e
PS> winget install --id Ollama.Ollama -e
PS> winget install --id Tailscale.Tailscale -e
PS> winget install --id GodotEngine.GodotEngine -e
PS> winget install --id BlenderFoundation.Blender -e
```

- [ ] Claude Code (native): `irm https://claude.ai/install.ps1 | iex`, then `claude` to sign in.
- [ ] VS Code extensions: Claude Code (`anthropic.claude-code`), WSL (`ms-vscode-remote.remote-wsl`), godot-tools (`geequlim.godot-tools`).
- [ ] Local model: `ollama pull gpt-oss:20b`.

**Verify:**

```powershell
PS> git --version; gh --version; code --version; claude --version; ollama list; tailscale status
```

## Phase 2 — WSL repair and setup

- [ ] Run the read-only diagnostic and read its output: `PS> powershell -ExecutionPolicy Bypass -File .\setup\windows\diagnose-wsl.ps1`
- [ ] Apply only the fixes it points to (each needs Fred's approval; some need admin and a reboot):
  - Virtualization disabled → enable SVM in the BIOS/UEFI.
  - Features off → `PS> dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart` and `PS> dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart`, then reboot.
  - Old WSL → `PS> wsl --update`.
  - No distro → `PS> wsl --install -d Ubuntu-24.04`.
- [ ] `%UserProfile%\.wslconfig`:

```ini
[wsl2]
memory=16GB
networkingMode=mirrored
```

- [ ] `/etc/wsl.conf` inside Ubuntu:

```ini
[boot]
systemd=true
```

Then `PS> wsl --shutdown` and reopen Ubuntu.

**Verify:**

```powershell
PS> wsl -l -v                                   # Ubuntu-24.04  Running  2
PS> wsl -d Ubuntu-24.04 -- uname -a             # Linux ... microsoft-standard-WSL2
$ curl -s localhost:11434/api/tags              # lists gpt-oss:20b (mirrored networking)
```

## Phase 3 — Toolchain in WSL

- [ ] Base packages:

```bash
$ sudo apt update && sudo apt install -y git git-lfs build-essential curl unzip jq \
    ffmpeg xvfb mesa-utils libgl1-mesa-dri
```

- [ ] GitHub CLI from the official apt repository (cli.github.com → Linux → Debian/Ubuntu), then `gh auth login`.
- [ ] Node LTS, uv, gdtoolkit, go-task, Bun (for the Discord channel plugin):

```bash
$ curl -fsSL https://fnm.vercel.app/install | bash && fnm install --lts
$ curl -LsSf https://astral.sh/uv/install.sh | sh
$ uv tool install "gdtoolkit==4.*"
$ sh -c "$(curl --location https://taskfile.dev/install.sh)" -- -d -b ~/.local/bin
$ curl -fsSL https://bun.sh/install | bash
```

- [ ] Godot 4.8 Linux binary and export templates from the 4.8-stable release (`godotengine/godot` on GitHub). The templates folder name must match the version, for example `4.8.stable`:

```bash
$ mkdir -p ~/.local/opt/godot ~/.local/share/godot/export_templates
$ unzip Godot_v4.8-stable_linux.x86_64.zip -d ~/.local/opt/godot
$ ln -s ~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64 ~/.local/bin/godot
$ unzip Godot_v4.8-stable_export_templates.tpz -d /tmp/tpl
$ mv /tmp/tpl/templates ~/.local/share/godot/export_templates/4.8.stable
```

- [ ] Claude Code inside WSL: `curl -fsSL https://claude.ai/install.sh | bash`, then `claude` to sign in. Enable sandboxing with `/sandbox`.
- [ ] Open the project from WSL with `code ~/work/arpg-live` (VS Code connects through the WSL extension).

**Verify:**

```bash
$ godot --headless --version && gdlint --version && task --version && bun --version
$ claude --version && gh auth status
```

## Phase 4 — GitHub wiring

- [ ] Repos `fredleal/arpg-live` and `fredleal/ci-workflows` created (private) and the foundation pushed (HANDOFF T3).
- [ ] `scripts/labels.sh` run once.
- [ ] Rulesets on `main` and `develop`: require a pull request (0 approvals, see architecture §Security), require status checks `godot-quality`, `godot-build` and `review` (ADR 0007), block force pushes and deletions.
- [ ] Settings → Pages → Source: GitHub Actions.
- [ ] Web export preset: **Progressive Web App → Enable**, keeping "Enable Cross Origin Isolation
      Headers" on. Without it the Pages build loads to a blank screen, because GitHub Pages cannot
      send the COOP/COEP headers that Godot's threaded web build needs (ADR 0011).
- [ ] CI installs Godot with `chickensoft-games/setup-godot` pinned to the same version as ADR 0001.
      Workflow steps call `task` targets only (AGENTS.md); build and deploy are separate jobs.
- [ ] Claude GitHub App installed on both repos (github.com/apps/claude).
- [ ] Secret `CLAUDE_CODE_OAUTH_TOKEN` from `claude setup-token`.
- [ ] Secret `VERCEL_TOKEN` (vercel.com → Account Settings → Tokens) for pull request previews (ADR 0012).
- [ ] GitHub Project "ARPG Live" with Status: Backlog, Ready, In progress, Waiting for Fred, Done.
- [ ] Pinned issue "Agent diary".

**Verify:** a PR that edits `README.md` runs both checks; after merge, **open the Pages URL in a
browser** and confirm the start scene actually renders. A green export step is not evidence that the
build boots.

## Phase 5 — Agent automation

- [ ] **Cloud environment** (claude.ai/code → environment settings): name `arpg`, network Limited with package managers (the default, which already allows GitHub release downloads), and the contents of `scripts/cloud-setup.sh` pasted into **Setup script**. Verify with a one-off run that prints `godot --headless --version` and runs `task check`.
- [ ] **Issue worker** scheduled task: repository `fredleal/arpg-live`, GitHub triggers on `issues.labeled` and on a pull request merged into `develop` or `night` (which can free an issue that waited for it), prompt from `docs/agent-prompts/issue-worker.md`. Fallback: a weekday schedule every 2 hours, 08:00–18:00, using the same prompt. The GitHub triggers need the Claude GitHub App (Phase 4).
- [ ] **Daily package** scheduled task: weekdays 18:00, prompt from `docs/agent-prompts/daily-package.md`.
- [ ] **Reviewer** workflow `.github/workflows/claude-review.yml` with `anthropics/claude-code-action` and `claude_code_oauth_token`, running after the required checks pass.
- [ ] **Discord notifications:** repository secrets `DISCORD_WEBHOOK_DIARY` and `DISCORD_WEBHOOK_CI`; workflow `discord-notify.yml` that forwards new comments on the "Agent diary" issue to `#agent-diary` and failed `main` builds to `#ci-alerts`.
- [ ] **Discord channel** (talk to a running local session; not needed for unattended runs):

```text
/plugin install discord@claude-plugins-official
/discord:configure <token>
```

```bash
$ claude --channels plugin:discord@claude-plugins-official
```

DM the bot on Discord; it replies with a pairing code. Then run `/discord:access pair <code>` and `/discord:access policy allowlist`.

**Verify:** labeling a test issue `agent:ready` starts a cloud run; the 18:00 task posts on "Agent diary"; the package appears in `#agent-diary`; a Discord DM reaches the local session and gets a reply.

## Phase 6 — Mac

- [ ] Claude Code (`claude update`), `gh auth login`, Godot 4.8 editor, Tailscale, GitHub mobile app on the phone.
- [ ] Obsidian folder "ARPG Live" for personal study notes (kept out of the repository).

## Phase 7 — End-to-end smoke test

1. Fred opens the issue "Change the background color of the start scene" with the Agent task form and the label `agent:ready`.
2. The issue worker runs in the cloud and opens a PR from a `<type>/<slug>` or `claude/` branch.
3. Checks pass and the PR comment shows a screenshot with the new color.
4. The reviewer adds `pre-approved` with a plain-language summary.
5. The daily package lists the PR.
6. Fred merges from the GitHub mobile app; Pages shows the new color.

**Done when** all six steps happen without touching the PC, and the usage spent is logged in `docs/HANDOFF.md` §6.

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| WSL does not open | Virtualization off, features missing, outdated WSL, broken distro | Run `diagnose-wsl.ps1` and follow Phase 2 |
| `claude` not found after install | Install directory not on PATH | Open a new terminal; see Claude Code "Fix your PATH" docs |
| Cloud run cannot download Godot | Host not on the environment allowlist | Add the GitHub release download hosts to Allowed domains |
| `godot --headless` export fails | Templates folder name mismatch | Rename to the exact version, for example `4.8.stable` |
| Web build on Pages shows a blank screen and never starts | Missing cross-origin isolation: the threaded web export needs COOP/COEP headers that Pages cannot send | Enable **Progressive Web App** in the web export preset (ADR 0011), re-export and redeploy |
| Usage-limit error in a run | Subscription window exhausted | Expected; runs resume after the window resets |
| Discord bot does not reply | Session not started with `--channels`, or Message Content Intent off | Restart with the channel flag; enable the intent; check pairing |
| Nothing arrives in `#agent-diary` | Webhook secret missing or wrong | Re-create the webhook and update `DISCORD_WEBHOOK_DIARY` |
