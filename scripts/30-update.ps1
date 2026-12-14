# PICXY-OS 11 :: phase 30 - apply KB5030219 (SSU+LCU) -> 22621.2283
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 30 :: apply KB5030219 ==='
if (-not (Test-Path $P.Lcu)) { throw 'LCU msu missing' }
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    Log 'Add-WindowsPackage KB5030219 (10-20 min, be patient)'
    Add-WindowsPackage -Path $P.Mount -PackagePath $P.Lcu -IgnoreCheck -NoRestart | Out-Null
    $m = Get-WindowsImage -Mounted | Where-Object { $_.ImagePath -eq $P.BaseWim }
    Log ('mounted image version: ' + $m.Version)
    if ($m.Version -like ('*' + $P.TargetBuild)) { Log 'target build reached OK' } else { Warn ('version ' + $m.Version + ' != ' + $P.TargetBuild) }
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Log 'update failed -> discarding mount'; Dismount-WindowsImage -Path $P.Mount -Discard }
}
if (-not $ok) { throw 'KB5030219 failed to install - build cannot reach 22621.2283' }
Log '=== Phase 30 done ==='
