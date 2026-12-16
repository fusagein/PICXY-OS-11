# PICXY-OS 11 :: first-logon LAUNCHER - must NEVER block the desktop.
# build-33 lesson: cleanup ran inline at FirstLogonCommands, so ANY hang inside it
# (AppXSvc / AppReadiness / Remove-AppxPackage / compact ...) froze the system at
# black screen + blinking cursor forever. Heavy work is detached into
# firstrun-worker.ps1 - the desktop comes up first, no matter what.
$ErrorActionPreference = 'SilentlyContinue'
$root = 'C:\PICXY'
$done = Join-Path $root 'FIRST_RUN_DONE'
$started = Join-Path $root 'FIRST_RUN_STARTED'
$worker = Join-Path $root 'firstrun-worker.ps1'
if ((Test-Path $done) -or (Test-Path $started)) { exit 0 }
if (-not (Test-Path $worker)) { exit 0 }
New-Item -ItemType File -Path $started -Force | Out-Null
Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File',$worker) -WindowStyle Hidden
exit 0
