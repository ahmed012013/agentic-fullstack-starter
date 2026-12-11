@echo off
title ECU VM Workbench - Windows 10 Debloater
echo ============================================
echo   Removing Windows 10 Bloatware Apps...
echo ============================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Debloat_Win10_ECU.ps1"
echo.
pause
