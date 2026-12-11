@echo off
title ECU VM Workbench - Initial Setup
echo ============================================
echo   ECU VM Workbench - Preparing Windows 10
echo ============================================
echo.

:: 1. Map Shared Folders to Z: and Y:
echo [1/4] Mapping Shared Folders (Z: = Software, Y: = ECU_Files)...
net use Z: /delete /y >nul 2>&1
net use Y: /delete /y >nul 2>&1
net use Z: "\\vmware-host\Shared Folders\Software" /persistent:yes
net use Y: "\\vmware-host\Shared Folders\ECU_Files" /persistent:yes

:: 2. Disable Sleep and Hibernate
echo [2/4] Setting High Performance power plan and disabling Sleep/Hibernate...
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c >nul 2>&1
powercfg /change standby-timeout-ac 0
powercfg /change monitor-timeout-ac 0
powercfg /h off

:: 3. Disable Windows Update service (prevent surprise reboots)
echo [3/4] Disabling Windows Update automatic service...
net stop wuauserv >nul 2>&1
sc config wuauserv start= disabled >nul 2>&1

:: 4. Add Windows Defender exclusions
echo [4/4] Adding Windows Defender exclusions...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Add-MpPreference -ExclusionPath 'C:\EVC','C:\ECU_Tools','C:\Program Files','C:\Program Files (x86)','Z:\','Y:\' -ErrorAction SilentlyContinue; Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction SilentlyContinue"

echo.
echo ============================================
echo   Done! Z: and Y: are now mapped in This PC.
echo ============================================
pause
