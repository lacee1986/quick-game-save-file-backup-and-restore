@echo off
title Mortal Shell 2 - Quick Backup
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0MortalShell2Backup.ps1" -Action Backup
echo.
pause
