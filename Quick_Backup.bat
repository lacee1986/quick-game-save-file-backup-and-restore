@echo off
title Days Gone - Quick Backup
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0DaysGoneBackup.ps1" -Action Backup
echo.
pause
