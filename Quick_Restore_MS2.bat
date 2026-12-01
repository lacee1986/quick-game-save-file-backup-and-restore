@echo off
title Mortal Shell 2 - Quick Restore
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0MortalShell2Backup.ps1" -Action Restore -Latest
echo.
pause
