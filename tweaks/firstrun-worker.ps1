# PICXY-OS 11 :: first-logon WORKER (detached by firstrun.ps1 launcher).
# Runs hidden AFTER the desktop is up - a hang here can never block logon.
# Progress/end state: C:\PICXY\firstrun.log (transcript) + FIRST_RUN_DONE marker.
$ErrorActionPreference = 'SilentlyContinue'
$log = 'C:\PICXY\firstrun.log'
Start-Transcript -Path $log -Append | Out-Null

# --- high performance plan, no hibernate, no fast startup ---
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
powercfg /hibernate off
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power" /v HiberbootEnabled /t REG_DWORD /d 0 /f

# --- per-user bloat removal (belt & suspenders over provisioned cleanup) ---
$kill = @('MicrosoftWindows.Client.WebExperience','Microsoft.BingWeather','Microsoft.BingNews','Microsoft.People','MSTeams','MicrosoftTeams','Clipchamp.Clipchamp','Microsoft.MicrosoftSolitaireCollection','Microsoft.GetHelp','Microsoft.WindowsFeedbackHub','Microsoft.YourPhone','Microsoft.ZuneMusic','Microsoft.ZuneVideo','Microsoft.OutlookForWindows','Microsoft.Todos','Microsoft.PowerAutomateDesktop','Microsoft.WindowsMaps','Microsoft.MicrosoftOfficeHub','Microsoft.WindowsAlarms','Microsoft.GamingApp','Microsoft.Xbox*')
foreach ($k in $kill) { Get-AppxPackage -Name $k | Remove-AppxPackage -ErrorAction SilentlyContinue }

# --- widgets / chat / search UI off ---
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v TaskbarDa /t REG_DWORD /d 0 /f
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v TaskbarMn /t REG_DWORD /d 0 /f
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v BingSearchEnabled /t REG_DWORD /d 0 /f

# --- dark mode + less animations + best performance ---
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v AppsUseLightTheme /t REG_DWORD /d 0 /f
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v SystemUsesLightTheme /t REG_DWORD /d 0 /f
reg add "HKCU\Control Panel\Desktop" /v UserPreferencesMask /t REG_BINARY /d 9012038010000000 /f
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" /v VisualFXSetting /t REG_DWORD /d 2 /f
reg add "HKCU\Control Panel\Desktop" /v DragFullWindows /t REG_SZ /d 0 /f
reg add "HKCU\Control Panel\Desktop" /v MenuShowDelay /t REG_SZ /d 0 /f

# --- gaming: GameDVR off (user scope), mouse accel off ---
reg add "HKCU\System\GameConfigStore" /v GameDVR_Enabled /t REG_DWORD /d 0 /f
reg add "HKCU\Software\Microsoft\GameBar" /v AllowAutoGameMode /t REG_DWORD /d 1 /f
reg add "HKCU\Software\Microsoft\GameBar" /v AutoGameModeEnabled /t REG_DWORD /d 1 /f
reg add "HKCU\Control Panel\Mouse" /v MouseSpeed /t REG_SZ /d 0 /f
reg add "HKCU\Control Panel\Mouse" /v MouseThreshold1 /t REG_SZ /d 0 /f
reg add "HKCU\Control Panel\Mouse" /v MouseThreshold2 /t REG_SZ /d 0 /f

# --- remove OneDrive startup + uninstall ---
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v OneDrive /f
Start-Process "$env:WINDIR\System32\OneDriveSetup.exe" -ArgumentList '/uninstall' -Wait -ErrorAction SilentlyContinue


# --- PICXY preset registry payload (user scope) ------------------------------
$regDir = 'C:\PICXY\reg'
if (Test-Path $regDir) {
    foreach ($r in @(Get-ChildItem -Path $regDir -Filter *.reg -ErrorAction SilentlyContinue)) {
        $code = (Start-Process -FilePath 'reg.exe' -ArgumentList ('import "' + $r.FullName + '"') -Wait -PassThru -WindowStyle Hidden).ExitCode
        Write-Host ("reg import " + $r.Name + " -> " + $code)
    }
}

# --- virtualization: no Windows hypervisor (VT-x stays free for emulators) ---
try {
    & bcdedit /set '{current}' hypervisorlaunchtype off | Out-Null
    Write-Host 'bcdedit: hypervisorlaunchtype off'
} catch { Write-Host ('bcdedit skipped: ' + $_.Exception.Message) }

# --- PICXY Tweaks: desktop shortcut (icon: tools.ico) ---
try {
    $sc = 'C:\PICXY\tools\install-shortcut.ps1'
    if (Test-Path $sc) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File $sc | Out-Null
        Write-Host 'PICXY Tweaks shortcut created'
    }
} catch { Write-Host ('PICXY Tweaks shortcut skipped: ' + $_.Exception.Message) }

# --- CompactOS (XPRESS4K) on SSD only: saves disk, negligible cost on NVMe ---
try {
    $part = Get-Partition -DriveLetter ($env:SystemDrive.Substring(0, 1))
    $pd   = Get-PhysicalDisk -DeviceNumber (Get-Disk -Number $part.DiskNumber).Number
    if ($pd.MediaType -eq 'SSD') {
        Write-Host ('CompactOS: SSD (' + $pd.FriendlyName + ') -> compact /compactos:always')
        & compact.exe /compactos:always | Out-Null
    } else {
        Write-Host ('CompactOS: MediaType=' + $pd.MediaType + ' -> skipped (HDD/eMMC)')
    }
} catch { Write-Host ('CompactOS skipped: ' + $_.Exception.Message) }

# --- finish ---
# PS modules KEPT - wiping System32\WindowsPowerShell\v1.0\Modules breaks every
# future PowerShell tool call (Get-AppxPackage etc.) after first logon
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v EnableFirstLogonAnimation /t REG_DWORD /d 0 /f
Set-Content -Path 'C:\PICXY\FIRST_RUN_DONE' -Value (Get-Date)
Stop-Transcript | Out-Null
