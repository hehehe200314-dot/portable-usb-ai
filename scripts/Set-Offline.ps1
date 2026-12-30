$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Firewall = Join-Path $PSScriptRoot "Firewall.ps1"
& $Firewall -Mode Offline
if ($LASTEXITCODE -ne 0) { throw "Failed to restore OFFLINE firewall state." }
Write-Host "OFFLINE mode restored. Keep this USB drive connected while using the app."
