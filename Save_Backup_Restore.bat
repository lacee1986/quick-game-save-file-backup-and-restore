@echo off
title Save Backup & Restore
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0SaveBackup.ps1"
