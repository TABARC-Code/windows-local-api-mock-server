# TABARC-Code
# Purpose: Start a local file-backed API mock server.
# Notes:
# - Uses Python standard library + our tiny mock_server.py
# - Writes a PID file for the Python server process
# - AutoPort exists because something always squats on 8000
# - I wrote this at a stupid hour, so keep it simple and it won't hurt you.

[CmdletBinding()]
param(
  [string]$Path = (Get-Location).Path,
  [int]$Port = 8000,
  [switch]$AutoPort,
  [string]$Bind = "127.0.0.1",
  [switch]$OpenBrowser,
  [string]$OpenPath = "/api/status",
  [string]$Config = "",
  [switch]$Quiet,
  [switch]$WritePid,
  [string]$PidFileName = ".local-api-mock.pid",
  [int]$DelayMs = 0,
  [switch]$ForceRestart
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Fail([string]$m) { Write-Error $m; exit 1 }
function ParamWasSet([string]$name) { $PSBoundParameters.ContainsKey($name) }

function Load-ConfigFile {
  param([string]$PathToConfig)
  if (-not $PathToConfig) { return $null }
  if (-not (Test-Path -LiteralPath $PathToConfig)) { Fail "Config not found: $PathToConfig" }
  try { Get-Content -Raw -LiteralPath $PathToConfig | ConvertFrom-Json } catch { Fail "Config parse failed: $($_.Exception.Message)"; return $null }
}

function Test-PortFree {
  param([int]$PortToTest, [string]$BindAddr)
  try {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Parse($BindAddr), $PortToTest)
    $listener.Start()
    $listener.Stop()
    $true
  } catch { $false }
}

function Find-FreePort {
  param([int]$StartPort, [string]$BindAddr, [int]$MaxTries = 50)
  $p = $StartPort
  for ($i = 0; $i -lt $MaxTries; $i++) {
    if (Test-PortFree -PortToTest $p -BindAddr $BindAddr) { return $p }
    $p++
  }
  Fail "Could not find a free port starting at $StartPort (tries=$MaxTries)."
  return $StartPort
}

function Get-LocalIPv4Hint {
  try {
    $ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
      Where-Object { $_.IPAddress -notlike "169.254.*" -and $_.IPAddress -ne "127.0.0.1" } |
      Select-Object -ExpandProperty IPAddress
    $ips | Select-Object -First 1
  } catch { $null }
}

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
  Fail "Python not found on PATH. Install Python 3 and try again."
}

$cfg = Load-ConfigFile -PathToConfig $Config
if ($cfg) {
  if ($cfg.path -and -not (ParamWasSet "Path")) { $Path = [string]$cfg.path }
  if ($cfg.port -and -not (ParamWasSet "Port")) { $Port = [int]$cfg.port }
  if ($null -ne $cfg.autoPort -and -not (ParamWasSet "AutoPort")) { $AutoPort = [bool]$cfg.autoPort }
  if ($cfg.bind -and -not (ParamWasSet "Bind")) { $Bind = [string]$cfg.bind }
  if ($null -ne $cfg.openBrowser -and -not (ParamWasSet "OpenBrowser")) { $OpenBrowser = [bool]$cfg.openBrowser }
  if ($cfg.openPath -and -not (ParamWasSet "OpenPath")) { $OpenPath = [string]$cfg.openPath }
  if ($null -ne $cfg.quiet -and -not (ParamWasSet "Quiet")) { $Quiet = [bool]$cfg.quiet }
  if ($null -ne $cfg.writePid -and -not (ParamWasSet "WritePid")) { $WritePid = [bool]$cfg.writePid }
  if ($cfg.pidFileName -and -not (ParamWasSet "PidFileName")) { $PidFileName = [string]$cfg.pidFileName }
  if ($null -ne $cfg.delayMs -and -not (ParamWasSet "DelayMs")) { $DelayMs = [int]$cfg.delayMs }
}

# Default PID behaviour: write it unless explicitly disabled.
if (-not (ParamWasSet "WritePid") -and (-not $cfg)) { $WritePid = $true }
if (-not (ParamWasSet "WritePid") -and $cfg -and $null -eq $cfg.writePid) { $WritePid = $true }

if (-not (Test-Path -LiteralPath $Path)) { Fail "Path does not exist: $Path" }
$fullPath = (Resolve-Path -LiteralPath $Path).Path

$routes = Join-Path $fullPath "routes"
if (-not (Test-Path -LiteralPath $routes)) { Fail "Routes folder not found: $routes (run New-Api-Mock.ps1)" }

$pidFile = Join-Path $fullPath $PidFileName

if (Test-Path -LiteralPath $pidFile) {
  $oldPid = (Get-Content -LiteralPath $pidFile -ErrorAction SilentlyContinue | Select-Object -First 1).Trim()
  $oldProc = $null
  if ($oldPid -match "^\d+$") { $oldProc = Get-Process -Id ([int]$oldPid) -ErrorAction SilentlyContinue }

  if ($oldProc) {
    if (-not $ForceRestart) {
      Fail "PID file exists and process is running (PID $oldPid). Use Stop-LocalApiMock.ps1 or pass -ForceRestart."
    } else {
      try { Stop-Process -Id ([int]$oldPid) -ErrorAction SilentlyContinue } catch {}
      try { Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue } catch {}
    }
  } else {
    try { Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue } catch {}
  }
}

if ($AutoPort) {
  $Port = Find-FreePort -StartPort $Port -BindAddr $Bind
} else {
  if (-not (Test-PortFree -PortToTest $Port -BindAddr $Bind)) {
    Fail "Port $Port is not available on $Bind. Use -AutoPort or choose another port."
  }
}

$baseUrl = "http://$Bind`:$Port"
$openUrl = $baseUrl + ($OpenPath.StartsWith("/") ? $OpenPath : "/$OpenPath")

if (-not $Quiet) {
  Write-Host "Mock root: $fullPath"
  Write-Host "Routes: $routes"
  Write-Host "Bind: $Bind"
  Write-Host "Port: $Port"
  Write-Host "Open URL: $openUrl"
  if ($Bind -eq "0.0.0.0") {
    $hint = Get-LocalIPv4Hint
    if ($hint) { Write-Host "LAN hint: http://$hint`:$Port$OpenPath" }
  }
  if ($WritePid) { Write-Host "PID file: $pidFile" }
  if ($DelayMs -gt 0) { Write-Host "Delay: $DelayMs ms per request" }
}

if ($OpenBrowser) { Start-Process $openUrl }

$serverPy = Join-Path $PSScriptRoot "server\mock_server.py"
if (-not (Test-Path -LiteralPath $serverPy)) { Fail "Server script missing: $serverPy" }

$pyArgs = @(
  $serverPy,
  "--routes", $routes,
  "--bind", $Bind,
  "--port", $Port.ToString()
)
if ($Quiet) { $pyArgs += "--quiet" }
if ($DelayMs -gt 0) { $pyArgs += @("--delay-ms", $DelayMs.ToString()) }

$proc = Start-Process -FilePath "python" -ArgumentList $pyArgs -WorkingDirectory $fullPath -PassThru

if ($WritePid) {
  Set-Content -LiteralPath $pidFile -Value $proc.Id -Encoding ASCII
}

try {
  $proc.WaitForExit()
} finally {
  if ($WritePid -and (Test-Path -LiteralPath $pidFile)) {
    try {
      $still = (Get-Content -LiteralPath $pidFile -ErrorAction SilentlyContinue | Select-Object -First 1).Trim()
      if ($still -eq $proc.Id.ToString()) { Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue }
    } catch {}
  }
}
