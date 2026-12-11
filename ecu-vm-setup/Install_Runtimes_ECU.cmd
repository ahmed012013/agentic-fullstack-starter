@echo off
title ECU VM Workbench - Offline Runtimes Installer
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================
echo   Installing 7-Zip, VC++ (x86/x64), .NET 8...
echo ============================================
echo.

echo [1/5] Installing 7-Zip...
"C:\Temp\Runtimes\7z-x64.exe" /S

echo [2/5] Installing Visual C++ 2015-2022 (x64)...
"C:\Temp\Runtimes\vc_redist.x64.exe" /install /passive /norestart

echo [3/5] Installing Visual C++ 2015-2022 (x86)...
"C:\Temp\Runtimes\vc_redist.x86.exe" /install /passive /norestart

echo [4/5] Installing .NET 8.0 Desktop Runtime (x64)...
"C:\Temp\Runtimes\dotnet8-desktop-x64.exe" /install /passive /norestart

echo [5/5] Installing .NET 8.0 Desktop Runtime (x86)...
"C:\Temp\Runtimes\dotnet8-desktop-x86.exe" /install /passive /norestart

echo.
echo ============================================
echo   All Runtimes Installed Successfully!
echo ============================================
pause
