@echo off
setlocal
cd /d "%~dp0"
title Portable USB AI - Installer
echo.
echo Portable USB AI installer
echo This downloads the portable Python runtime, llama.cpp CPU runtime and Qwen model onto this drive.
echo Ensure you have at least 4 GB free and an internet connection.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1"
if errorlevel 1 (
  echo.
  echo Installation failed. See the error above and docs\TROUBLESHOOTING.md.
  pause
  exit /b 1
)
echo.
echo Installation completed. Run START.bat.
pause
