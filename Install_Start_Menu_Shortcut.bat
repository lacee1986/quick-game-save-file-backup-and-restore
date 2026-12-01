@echo off
title Install Start Menu Shortcuts
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Create_Start_Menu_Shortcuts.ps1"
echo.
pause
