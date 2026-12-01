@echo off
title Install Start Menu Shortcuts
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install_Start_Menu_Shortcut.ps1"
echo.
pause
