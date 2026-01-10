# TABARC-Code
# Purpose: Create a mock API folder layout with example routes.
# Notes:
# - This is idiot-proofing, not artistry.
# - Refuses to overwrite unless -Force.

[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)]
  [string]$Path,

  [switch]$Force,
  [switch]$OpenFolder
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-FileIfMissing {
  param([string]$FilePath, [string]$Content, [switch]$ForceWrite)
  if ((Test-Path -LiteralPath $FilePath) -and (-not $ForceWrite)) {
    Write-Host "Skip existing: $FilePath"
    return
  }
  $dir = Split-Path -Parent $FilePath
  if ($dir -and -not (Test-Path -LiteralPath $dir)) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
  }
  Set-Content -LiteralPath $FilePath -Value $Content -Encoding UTF8
  Write-Host "Wrote: $FilePath"
}

$full = (Resolve-Path -LiteralPath (New-Item -ItemType Directory -Force -Path $Path).FullName).Path
$routes = Join-Path $full "routes"
New-Item -ItemType Directory -Force -Path $routes | Out-Null

$apiDir = Join-Path $routes "api"
New-Item -ItemType Directory -Force -Path $apiDir | Out-Null

$status = @'
{
  "ok": true,
  "service": "mock",
  "ts": "replace-me",
  "note": "If you can see this, routing works."
}
'@

$forbidden = @'
{
  "ok": false,
  "error": "forbidden",
  "note": "This is a demo 403. Your real auth system is probably worse."
}
'@

$slow = @'
{
  "ok": true,
  "note": "Pair this with -DelayMs 1200 to simulate a slow backend. Pain, but realistic."
}
'@

Write-FileIfMissing -FilePath (Join-Path $apiDir "status.json") -Content $status -ForceWrite:$Force
Write-FileIfMissing -FilePath (Join-Path $apiDir "forbidden__403.json") -Content $forbidden -ForceWrite:$Force
Write-FileIfMissing -FilePath (Join-Path $apiDir "slow__200.json") -Content $slow -ForceWrite:$Force

$local = @"
Mock created.

Routes live in: routes\

Examples:
- GET /api/status -> routes/api/status.json
- GET /api/forbidden -> routes/api/forbidden__403.json

Status codes: add __<code> before the extension.

Yeah it's basic. That's the point.
"@
Write-FileIfMissing -FilePath (Join-Path $full "README.local.txt") -Content $local -ForceWrite:$Force

if ($OpenFolder) { Start-Process explorer.exe $full }
Write-Host "Done: $full"
