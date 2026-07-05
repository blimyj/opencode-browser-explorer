# Quickstart: LLM browser exploration with opencode + playwright-cli (Windows)

An opencode agent running a local model drives a real Chrome to explore the Angular/ADFS
app step by step, seeing the DOM, network, console, and Angular component state. Everything
runs through one shared headed Chrome on `127.0.0.1:9222`. The agent talks to it with
`playwright-cli` shell commands. No MCP server is involved.

Flow: opencode (local model) runs playwright-cli via bash, playwright-cli drives Chrome over
CDP on port 9222, and Chrome loads your app.

## 0. Prerequisites (once per machine)

| Need | Check / install |
|---|---|
| Node.js 18+ | `node -v` |
| Chrome (recent) | Installed and auto-updated. Very old builds crash the daemon. |
| A local model | e.g. Ollama running (`ollama serve`) with a model pulled (`ollama pull qwen2.5-coder:7b`) |
| opencode | Installed and able to reach your local model |
| playwright-cli | `npm i -g @playwright/cli`, then `playwright-cli --help` |

## 1. Where the files live

Keep everything inside the project folder so it travels as a unit. Layout:

```
<project-root>\                         (launch opencode from here)
├─ .opencode\
│  └─ agents\
│     └─ browser-explorer.md            the agent (portable; no edits needed)
├─ browser-agent\
│  ├─ ng-tree.js                        Angular component-tree snippet (portable)
│  ├─ launch-chrome-agent.ps1           Chrome launcher (edit Chrome path per machine)
│  └─ QUICKSTART.md                     this file
└─ chrome-agent-profile\                generated, gitignored, machine-specific (see below)
```

On startup opencode looks for `.opencode/` starting in the current working directory and
traversing up to the nearest Git directory. Two consequences:

1. Launch opencode from `<project-root>`, the folder that contains `.opencode\`. If you `cd`
   into a subfolder first, it won't find the agent.
2. The agent's Angular command uses a relative path (`browser-agent\ng-tree.js`), resolved
   against opencode's working directory. Launching from the root makes both the agent and
   its file paths resolve.

If you want this agent available in every project instead, put `browser-explorer.md` in the
global folder `~/.config/opencode/agents/` (`%USERPROFILE%\.config\opencode\agents\` on
Windows). The tradeoff is that the relative `browser-agent\ng-tree.js` path then only works
when your working directory is this project, so project-level is the simpler choice for a
portable setup.

## 2. Configure for this machine

Per laptop you set one thing; everything else is portable. The agent uses opencode's default
model, so there's nothing to set there.

The Chrome path. The launcher auto-detects a standard Chrome install. If Chrome is somewhere
non-standard, or you use Chrome-for-Testing, point it explicitly by either:
- setting an env var: `$env:CHROME_PATH = "C:\path\to\chrome.exe"`, or
- editing `$ChromeOverride` at the top of `browser-agent\launch-chrome-agent.ps1`.

If you have no recent Chrome, run `playwright-cli install-browser chromium` and set
`CHROME_PATH` to that binary.

## 3. Launch the shared Chrome (own terminal, leave it running)

From the project root:

```powershell
.\browser-agent\launch-chrome-agent.ps1 http://localhost:4200/login
```

This opens Chrome with `--remote-debugging-port=9222` and
`--user-data-dir=<project>\chrome-agent-profile`, isolated from your personal Chrome. The
isolated profile is required. Without it Chrome ignores the debugging port.

On the first run on a machine, log into ADFS in that window. Cookies persist in the profile,
so later sessions start already authenticated.

Sanity-check: `curl http://127.0.0.1:9222/json/version` should return JSON.

## 4. Start opencode and select the agent

From the project root:

```
opencode
```

Pick the `browser-explorer` agent. It's a `primary` agent, so it appears in the agent
switcher. Then give it a task, for example:

> Log in as alice / wonderland, then explore the dashboard. Report the Angular components
> on each page and any API calls the login triggered.

It runs, on its own: `playwright-cli attach --cdp http://127.0.0.1:9222`, then `--raw
snapshot`, `fill`, `click`, `requests`, `console`, and the ng-tree `eval`.

## 5. What the agent can see (all native to playwright-cli)

| Channel | Command | Example output |
|---|---|---|
| DOM / a11y tree | `--raw snapshot` | `button "Sign in" [disabled] [ref=f1e17]` |
| Network list | `requests` | `1. [POST] /api/v1/auth/token => [500]` |
| Network detail | `request 1` | status, headers, duration, type |
| Request/response body | `request-body 1` / `response-body 1` | `{"username":"alice",...}` |
| Console | `console` | `[LOG] Angular is running in development mode` |
| Angular state | `--raw eval (ng-tree.js)` | `LoginComponent { loading:false, error:null }` |

The Angular command depends on which shell opencode uses:
- PowerShell: `playwright-cli --raw eval (Get-Content -Raw browser-agent\ng-tree.js)`
- bash: `playwright-cli --raw eval "$(cat browser-agent/ng-tree.js)"`

## 6. Porting to a new laptop

Copy these as-is:
- `.opencode\agents\browser-explorer.md`
- `browser-agent\` (all of it: `ng-tree.js`, `launch-chrome-agent.ps1`, this file)

Do not copy `chrome-agent-profile\`. It's machine-specific browser data, gitignored and
large. It's recreated on first launch; just re-do the one-time ADFS login there.

Then on the new machine:
1. Install prereqs (section 0): Node, Chrome, Ollama and a model, opencode, `npm i -g @playwright/cli`.
2. Set `CHROME_PATH` if Chrome isn't in a standard location (section 2).
3. Launch Chrome (section 3) and log into ADFS once.
4. Start opencode from the project root (section 4).

No code changes, only possibly the Chrome path.

## Verify end to end

1. `curl http://127.0.0.1:9222/json/version` returns JSON.
2. In opencode, ask browser-explorer to "attach and snapshot the current page". You should get
   an accessibility tree with `[ref=...]` handles.
3. Ask it to "read the Angular component tree". You should get a JSON array. If you get
   `Angular debug API unavailable (production build?)`, rebuild the app in dev mode.
4. Ask it to log in, then "show the network requests". You should see the auth POST.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| opencode doesn't list the agent | You launched opencode from a subfolder. Launch from the project root (the folder containing `.opencode\`). |
| Port 9222 not responding | Chrome launched without `--user-data-dir`, so it merged into your personal Chrome. Close all Chrome windows and relaunch via the script. |
| Chrome not found on launch | Set `$env:CHROME_PATH` or `$ChromeOverride` (section 2), or run `playwright-cli install-browser chromium`. |
| Agent can't run commands | `permission.bash` in the agent file must allow `playwright-cli *`; confirm playwright-cli is on PATH. |
| `eval` errors on the ng snippet | Wrong shell form. Use the bash `"$(cat ...)"` variant instead of PowerShell `(Get-Content ...)`. |
| ng-tree path not found | opencode wasn't launched from the project root, so `browser-agent\ng-tree.js` doesn't resolve. |
| Login doesn't persist | You launched with a different `--user-data-dir`. Always use the script; it fixes the path relative to itself. |
