@echo off
title Install Mortal Shell 2 Start Menu Shortcuts
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Create_MS2_Shortcuts.ps1"
echo.
pause
