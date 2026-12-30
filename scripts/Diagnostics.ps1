$ErrorActionPreference = "Continue"
Write-Host "=== Portable USB AI diagnostics ===" -ForegroundColor Cyan
$Root = Split-Path -Parent $PSScriptRoot
Write-Host "Project root: $Root"
$DriveLetter = [IO.Path]::GetPathRoot($Root).Substring(0,1)
Write-Host ("USB drive: " + $DriveLetter + ":")
Get-PSDrive -Name $DriveLetter | Format-List Name,Used,Free

$Python = Join-Path $Root "runtime\python\python.exe"
$LlamaDir = Join-Path $Root "runtime\llama"
$Model = Join-Path $Root "models\qwen2.5-1.5b-instruct-q4_k_m.gguf"
$Server = Get-ChildItem $LlamaDir -Filter "llama-server.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1

Write-Host ""
Write-Host "--- Python ---"
if (Test-Path $Python) { & $Python --version } else { Write-Host "MISSING: $Python" -ForegroundColor Red }

Write-Host ""
Write-Host "--- llama.cpp ---"
if ($Server) { Write-Host "Found: $($Server.FullName)"; & $Server.FullName --version } else { Write-Host "MISSING: llama-server.exe under $LlamaDir" -ForegroundColor Red }

Write-Host ""
Write-Host "--- Model ---"
if (Test-Path $Model) {
    $ModelInfo = Get-Item $Model
    Write-Host ("Found: {0} ({1:N2} GB)" -f $ModelInfo.FullName,($ModelInfo.Length / 1GB))
} else { Write-Host "MISSING: $Model" -ForegroundColor Red }

Write-Host ""
Write-Host "--- Configuration ---"
$ConfigPath = Join-Path $Root "config\settings.json"
if (Test-Path $ConfigPath) { Get-Content $ConfigPath -Raw | ConvertFrom-Json | Format-List }
Write-Host ""
Write-Host "Diagnostics finished. Copy this entire output when asking for help."
