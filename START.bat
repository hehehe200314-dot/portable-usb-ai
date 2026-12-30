@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Portable USB AI

echo.
echo ==========================================
echo          PORTABLE USB AI
echo ==========================================
echo.

if not exist "config\settings.json" (
  echo ERROR: config\settings.json is missing.
  echo Extract the complete package and run INSTALL.bat.
  pause
  exit /b 1
)
if not exist "runtime\python\python.exe" (
  echo ERROR: Portable Python is missing. Run INSTALL.bat first.
  pause
  exit /b 1
)
if not exist "models\qwen2.5-1.5b-instruct-q4_k_m.gguf" (
  echo ERROR: AI model is missing. Run INSTALL.bat first.
  pause
  exit /b 1
)

rem Read the actual llama-server path saved by the installer.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $c=Get-Content '%~dp0config\settings.json' -Raw | ConvertFrom-Json; $p=Join-Path '%~dp0' $c.llama_server; if (-not (Test-Path -LiteralPath $p)) { Write-Host ('ERROR: llama-server not found: '+$p) -ForegroundColor Red; exit 2 }; exit 0"
if errorlevel 1 (
  echo.
  echo ERROR: llama.cpp is missing or its configured path is invalid.
  echo Run INSTALL.bat again. If installation fails, send the full error.
  pause
  exit /b 1
)

echo Checking that the dashboard port is available...
powershell.exe -NoProfile -Command "$l=Get-NetTCPConnection -State Listen -LocalPort 8080 -ErrorAction SilentlyContinue; if($l){Write-Host 'ERROR: Port 8080 is already in use.' -ForegroundColor Red; exit 1}"
if errorlevel 1 (
  echo Close the other application using port 8080, then retry.
  pause
  exit /b 1
)

echo.
echo Starting Portable USB AI with administrator permission.
echo Approve the Windows prompt. Keep the USB connected.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~dp0runtime\python\python.exe' -ArgumentList @('%~dp0app\server.py') -WorkingDirectory '%~dp0' -Verb RunAs"
if errorlevel 1 (
  echo Could not request administrator permission.
  pause
  exit /b 1
)
echo A separate application window should open. Do not close it while using the AI.
timeout /t 3 >nul
endlocal
