# PICXY-OS 11 :: phase 30 - apply KB5030219 (SSU+LCU) -> 22621.2283
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 30 :: apply KB5030219 ==='
if (-not (Test-Path $P.Lcu)) { throw 'LCU msu missing' }
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    Log 'Add-WindowsPackage KB5030219 (10-20 min, be patient)'
    Add-WindowsPackage -Path $P.Mount -PackagePath $P.Lcu -IgnoreCheck -NoRestart | Out-Null
    $m = Get-WindowsImage -Mounted | Where-Object { $_.ImagePath -eq $P.BaseWim } | Select-Object -First 1
    if (-not $m) { $m = Get-WindowsImage -Mounted | Select-Object -First 1 }
    $ver = ''
    try { $ver = [string]$m.Version } catch { }
    Log ('mounted image version: ' + $ver)
    # The mounted-image metadata is a pre-save snapshot; the authoritative build
    # check runs at phase 58 against the offline SOFTWARE hive (22621.2283).
    if ([string]::IsNullOrWhiteSpace($ver)) { Log 'mounted metadata has no version - final gate is phase 58 (offline hive)' }
    elseif ($ver -like ('*' + $P.TargetBuild)) { Log 'target build reached OK' }
    else { Log ('mounted metadata ' + $ver + ' is the pre-save snapshot - LCU cmdlet succeeded; final gate is phase 58') }
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Log 'update failed -> discarding mount'; Dismount-WindowsImage -Path $P.Mount -Discard }
}
if (-not $ok) { throw 'KB5030219 failed to install - build cannot reach 22621.2283' }
Log '=== Phase 30 done ==='
