# PICXY-OS 11 :: phase 20 - extract ISO + export single edition wim
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 20 :: extract & export image ==='
$disk = Mount-DiskImage -ImagePath $P.Iso -PassThru
try {
    Start-Sleep -Seconds 3
    $drive = ($disk | Get-Volume).DriveLetter
    $srcRoot = "${drive}:\"
    $srcWim = Join-Path $srcRoot 'sources\install.wim'
    if (-not (Test-Path $srcWim)) { $srcWim = Join-Path $srcRoot 'sources\install.esd' }
    New-Item -ItemType Directory -Force -Path $P.IsoDir | Out-Null
    if (Test-Path $P.BaseWim) { Remove-Item $P.BaseWim -Force }
    Log ('exporting edition #' + $P.EditionIndex + ' with max compression')
    Export-WindowsImage -SourceImagePath $srcWim -SourceIndex $P.EditionIndex -DestinationImagePath $P.BaseWim -CompressionType Max | Out-Null
    Log ('export ok: ' + [math]::Round((Get-Item $P.BaseWim).Length / 1GB, 2) + ' GB')
    Log 'copying ISO payload'
    robocopy $srcRoot $P.IsoDir /E /XF install.wim install.esd /NFL /NDL /NJH /NJS /R:2 /W:2 | Out-Null
    if ($LASTEXITCODE -ge 8) { throw ('robocopy failed: ' + $LASTEXITCODE) }
    Log 'clearing read-only attributes (boot.wim from ISO comes read-only)'
    & attrib.exe -R (Join-Path $P.IsoDir '*') /S /D | Out-Null
}
finally { Dismount-DiskImage -ImagePath $P.Iso | Out-Null }
Log 'staging $OEM$ (sources) + autounattend (root)'
$oemSrc = Join-Path $P.Oem '$OEM$'
if (-not (Test-Path -LiteralPath $oemSrc)) { throw ('oem payload missing from repo: ' + $oemSrc) }
Copy-Item -LiteralPath $oemSrc -Destination (Join-Path $P.IsoDir 'sources') -Recurse -Force
Copy-Item -Path (Join-Path $P.Root 'autounattend.xml') -Destination (Join-Path $P.IsoDir 'autounattend.xml') -Force
Log '=== Phase 20 done ==='
