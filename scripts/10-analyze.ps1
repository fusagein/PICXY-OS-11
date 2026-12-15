# PICXY-OS 11 :: phase 10 - analyze base ISO
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 10 :: analyze base ISO ==='
if (-not (Test-Path $P.Iso)) { throw ('ISO missing: ' + $P.Iso) }
$disk = Mount-DiskImage -ImagePath $P.Iso -PassThru
try {
    Start-Sleep -Seconds 3
    $drive = ($disk | Get-Volume).DriveLetter
    if (-not $drive) { throw 'ISO drive letter not found' }
    $srcWim = "${drive}:\sources\install.wim"
    if (-not (Test-Path $srcWim)) { $srcWim = "${drive}:\sources\install.esd" }
    if (-not (Test-Path $srcWim)) { throw 'install.wim/esd not found on ISO' }
    $imgs = @(Get-WindowsImage -ImagePath $srcWim)
    $imgs | Format-Table ImageIndex, ImageName, Version, ImageSize -AutoSize | Out-String | Write-Host
    $t = $imgs | Where-Object { $_.ImageIndex -eq $P.EditionIndex }
    if (-not $t) { throw ('image index ' + $P.EditionIndex + ' not found on ISO') }
    # WIM list mode leaves Version empty on some media -> ask DISM for the single index
    $ver = $null
    try {
        $info = (& dism.exe /English /Get-WimInfo /WimFile:$srcWim /Index:$($P.EditionIndex) 2>&1 | Out-String)
        $m = [regex]::Match($info, 'Version\s*:\s*([0-9]+\.[0-9]+\.[0-9]+)')
        if ($m.Success) { $ver = $m.Groups[1].Value }
    } catch { }
    if (-not $ver -and $t.Version) { $ver = $t.Version }
    if (-not $ver) { Warn ('could not read the base build number from ' + $srcWim) }
    elseif ($ver -ne $P.BaseBuild) { Log ('base build: ' + $ver + ' (config expects ' + $P.BaseBuild + ' - the LCU brings it to ' + $P.TargetBuild + ')') }
    else { Log ('base build OK: ' + $ver) }
    Set-Content -Path (Join-Path $P.Work 'target-edition.txt') -Value $t.ImageName
    Log ('target edition #' + $P.EditionIndex + ' -> ' + $t.ImageName)
}
finally { Dismount-DiskImage -ImagePath $P.Iso | Out-Null }
Log '=== Phase 10 done ==='
