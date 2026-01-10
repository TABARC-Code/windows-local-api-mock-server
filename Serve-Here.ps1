# TABARC-Code
# Purpose: Serve the current directory as a mock quickly.
# Notes:
# - This expects a routes/ folder in the current directory. If not, make one.

[CmdletBinding()]
param(
  [int]$Port = 8000,
  [switch]$AutoPort,
  [string]$Bind = "127.0.0.1",
  [switch]$OpenBrowser,
  [string]$OpenPath = "/api/status",
  [int]$DelayMs = 0
)

$here = (Get-Location).Path
& (Join-Path $PSScriptRoot "Start-LocalApiMock.ps1") -Path $here -Port $Port -AutoPort:$AutoPort -Bind $Bind -OpenBrowser:$OpenBrowser -OpenPath $OpenPath -DelayMs $DelayMs
