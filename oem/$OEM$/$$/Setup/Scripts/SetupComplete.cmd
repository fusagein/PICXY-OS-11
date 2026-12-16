@echo off
setlocal
rem ================= PICXY-OS 11 :: SetupComplete (before first logon) =================
rem Takes ownership of the first-boot cleanup discussed in the preset studio.

rem --- 1) volume label -------------------------------------------------------------
label %SystemDrive% OS >nul 2>&1

rem --- 2) power: high performance, no hibernate / fast startup ---------------------
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c >nul 2>&1
powercfg /hibernate off >nul 2>&1
powercfg -h -size 0 >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power" /v HiberbootEnabled /t REG_DWORD /d 0 /f >nul 2>&1

rem --- 3) post-install leftovers --------------------------------------------------
del /f /q "%SystemDrive%\WinPEpge.sys" >nul 2>&1
attrib -s -h "%SystemDrive%\WinPEpge.sys" >nul 2>&1
del /f /q "%SystemDrive%\WinPEpge.sys" >nul 2>&1
del /f /q "%SystemDrive%\DumpStack.log" >nul 2>&1
del /f /q "%SystemDrive%\DumpStack.log.tmp" >nul 2>&1
rd /s /q "%SystemDrive%\$WINDOWS.~BT" >nul 2>&1
rd /s /q "%SystemDrive%\$WINDOWS.~LS" >nul 2>&1
rd /s /q "%SystemDrive%\$system.sav" >nul 2>&1
rd /s /q "%SystemDrive%\users\defaultuser0" >nul 2>&1
del /f /q "%WINDIR%\System32\OneDriveSetup.exe" >nul 2>&1

rem --- 4) services that must stay off (belt & suspenders) -------------------------
for %%S in (BDESVC WbioSrvc NgcSvc NgcCtnrSvc WalletService XblAuthManager XblGameSave XboxNetApiSvc XboxGipSvc) do (
  sc config %%S start= disabled >nul 2>&1
  sc stop %%S >nul 2>&1
)

rem --- 5) machine-scope registry payloads ----------------------------------------
for %%R in ("OEM-Information.reg" "No-BitLocker-No-Hello.reg" "New-Text-Document.reg") do (
  if exist "%SystemDrive%\PICXY\reg\%%~R" reg import "%SystemDrive%\PICXY\reg\%%~R" >nul 2>&1
)

rem --- first-logon animation off (must be set BEFORE the first logon) --
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableFirstLogonAnimation /t REG_DWORD /d 0 /f >nul 2>&1
rem --- 5b) tools panel shortcut moved to firstrun-worker (post-desktop)

rem --- 6) password never expires -------------------------------------------------
net accounts /maxpwage:unlimited >nul 2>&1
exit /b 0
