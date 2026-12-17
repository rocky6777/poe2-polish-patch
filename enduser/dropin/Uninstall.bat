@echo off
title PoE2 Polish - Uninstall
REM Runs Install-DropIn.ps1 with the execution policy bypassed (downloaded scripts are blocked otherwise).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-DropIn.ps1" -Uninstall
echo.
pause
