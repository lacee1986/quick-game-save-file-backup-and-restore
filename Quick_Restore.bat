@echo off
title Days Gone - Quick Restore
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0DaysGoneBackup.ps1" -Action Restore -Latest
echo.
pause
