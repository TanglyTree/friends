@echo off
rem Double-click to open the Friends installer checklist. Runs only this script, for this window only.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-Friends.ps1" %*
echo.
pause
