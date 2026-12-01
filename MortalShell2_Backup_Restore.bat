@echo off
title Mortal Shell 2 - Save Backup & Restore
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0MortalShell2Backup.ps1"
