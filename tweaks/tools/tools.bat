@echo off
rem PICXY-OS 11 :: tools panel launcher (desktop shortcut "tools")
setlocal
set "HERE=%~dp0"
set "GUI=%HERE%tools-gui.ps1"
if not exist "%GUI%" (
    echo [PICXY tools] tools-gui.ps1 not found next to this file.
    pause
    exit /b 1
)
net session >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
start "" /b powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%GUI%"
exit /b
