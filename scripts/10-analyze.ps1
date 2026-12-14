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
    if ($t.Version -ne $P.BaseBuild) { Warn ('base build is ' + $t.Version + ' (expected ' + $P.BaseBuild + ')') }
    else { Log ('base build OK: ' + $t.Version) }
    Set-Content -Path (Join-Path $P.Work 'target-edition.txt') -Value $t.ImageName
    Log ('target edition #' + $P.EditionIndex + ' -> ' + $t.ImageName)
}
finally { Dismount-DiskImage -ImagePath $P.Iso | Out-Null }
Log '=== Phase 10 done ==='
