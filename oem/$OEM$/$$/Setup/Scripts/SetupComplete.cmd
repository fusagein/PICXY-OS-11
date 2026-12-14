@echo off
rem PICXY-OS 11 first-boot tuning
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c >nul 2>&1
powercfg /hibernate off >nul 2>&1
del /f /q "C:\Windows\System32\OneDriveSetup.exe" >nul 2>&1
exit /b 0
