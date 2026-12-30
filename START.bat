@echo off
setlocal
cd /d "%~dp0"
title Portable USB AI
if not exist "runtime\python\python.exe" (
  echo Portable Python is missing. Run INSTALL.bat first.
  pause
  exit /b 1
)
if not exist "runtime\llama\llama-server.exe" (
  echo llama.cpp runtime is missing. Run INSTALL.bat first.
  pause
  exit /b 1
)
if not exist "models\qwen2.5-1.5b-instruct-q4_k_m.gguf" (
  echo Model is missing. Run INSTALL.bat first.
  pause
  exit /b 1
)
echo Requesting Administrator permission for Windows Firewall control...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~dp0runtime\python\python.exe' -ArgumentList @('%~dp0app\server.py') -WorkingDirectory '%~dp0' -Verb RunAs"
if errorlevel 1 (
  echo Could not start the app. Check administrator permission.
  pause
)
