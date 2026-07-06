# opencode-browser-explorer

An opencode agent that drives a headed Chrome to explore
a web app step by step, reading the DOM, network, console, and Angular component state
through playwright-cli over CDP.

Flow: opencode (local model) runs playwright-cli via its bash tool, playwright-cli drives
a headed Chrome over CDP on port 9222, and that Chrome loads your app.

## Layout

```
.
├─ .opencode/agents/browser-explorer.md   # agent (bash scoped to playwright-cli)
├─ .gitignore
└─ browser-agent/
   ├─ QUICKSTART.md                       # full setup and porting checklist
   ├─ launch-chrome-agent.ps1             # launches Chrome on :9222 (Windows)
   └─ ng-tree.js                          # Angular component-tree extractor (passed to playwright-cli eval)
```

## Get started

Read `browser-agent/QUICKSTART.md`. The short version:

1. Install prereqs: Node 18+, Chrome, a local model (e.g. Ollama), opencode, `npm i -g @playwright/cli`.
2. Launch Chrome: `.\browser-agent\launch-chrome-agent.ps1 <your-app-url>` (set `CHROME_PATH` if Chrome is non-standard).
3. Run `opencode` from this folder and pick the `browser-explorer` agent.

Launch opencode from this repo root, as it finds the agent by
searching the working directory up to the nearest Git directory. And always start Chrome with
the script, since the isolated `--user-data-dir` is required or Chrome ignores the debug port.
