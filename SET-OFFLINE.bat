@echo off
setlocal
cd /d "%~dp0"
echo Restoring Portable USB AI firewall rules to OFFLINE...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File ""%~dp0scripts\Set-Offline.ps1""'"
