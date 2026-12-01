@echo off
title Days Gone - Save Backup & Restore
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0DaysGoneBackup.ps1"
