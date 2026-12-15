# PICXY-OS 11 :: create the "PICXY Tweaks" desktop shortcut (icon + bat launcher)
$ErrorActionPreference = 'SilentlyContinue'
$bat  = 'C:\PICXY\tools\tools.bat'
$icon = 'C:\PICXY\tools\tools.ico'
if (-not (Test-Path $bat)) { Write-Host 'tools.bat missing'; exit 1 }

$targets = @(
    (Join-Path $env:PUBLIC 'Desktop'),
    [Environment]::GetFolderPath('Desktop'),
    'C:\Users\ADMIN\Desktop'
) | Select-Object -Unique

$sh = New-Object -ComObject WScript.Shell
foreach ($dir in $targets) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    Remove-Item (Join-Path $dir 'tools.lnk') -Force -ErrorAction SilentlyContinue
    $lnkPath = Join-Path $dir 'PICXY Tweaks.lnk'
    $lnk = $sh.CreateShortcut($lnkPath)
    $lnk.TargetPath       = $bat
    $lnk.WorkingDirectory = 'C:\PICXY\tools'
    $lnk.IconLocation     = $icon + ',0'
    $lnk.WindowStyle      = 7
    $lnk.Description      = 'PICXY Tweaks - firewall, DNS, system tweaks'
    $lnk.Save()
    Write-Host ('shortcut: ' + $lnkPath)
}
