<#
  Launch a single headed Chrome that playwright-cli attaches to over CDP.

  Usage:
    .\browser-agent\launch-chrome-agent.ps1 https://your-app.example.com
    .\browser-agent\launch-chrome-agent.ps1               # defaults to the URL below

  Notes:
   - The isolated --user-data-dir is required. Without it, Chrome hands the URL to
     your already-running personal Chrome and ignores --remote-debugging-port.
   - Port 9222 binds to loopback only (localhost), which is what we want.
   - Log into ADFS once in this window; cookies persist in the profile folder.
#>
param(
  [string]$Url = "http://localhost:4200/login"
)

# ---------------------------------------------------------------------------
# PER-MACHINE CONFIG
# Set the CHROME_PATH env var, OR hard-code $ChromeOverride below. Leave both
# empty to auto-detect a standard Chrome install.
# ---------------------------------------------------------------------------
$ChromeOverride = ""   # e.g. "C:\Program Files\Google\Chrome\Application\chrome.exe"
                       # or a Chrome-for-Testing binary from `playwright-cli install-browser chromium`

# Isolated, gitignored profile living next to the project (sibling of this script's parent).
# Always resolves relative to the script, so it works from any laptop / working dir.
$userDataDir = Join-Path (Split-Path $PSScriptRoot -Parent) "chrome-agent-profile"

# Resolve Chrome: env var > in-script override > standard install locations.
$chrome = $env:CHROME_PATH
if (-not $chrome) { $chrome = $ChromeOverride }
if (-not $chrome) {
  foreach ($p in @(
    "C:\Program Files\Google\Chrome\Application\chrome.exe",
    "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
  )) { if (Test-Path $p) { $chrome = $p; break } }
}
if (-not $chrome -or -not (Test-Path $chrome)) {
  Write-Error "Chrome not found. Set `$env:CHROME_PATH or edit `$ChromeOverride in this script, or run 'playwright-cli install-browser chromium' and point it at that binary."
  exit 1
}

Write-Host "Launching Chrome on http://127.0.0.1:9222"
Write-Host "  profile: $userDataDir"
Write-Host "  url:     $Url"

& $chrome `
  --remote-debugging-port=9222 `
  --user-data-dir="$userDataDir" `
  $Url
