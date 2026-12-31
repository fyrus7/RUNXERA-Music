@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -File "%~dp0Build-FR265.ps1"
pause
