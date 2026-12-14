# PICXY-OS 11 :: phase 60 - inject tweaks/first-run + compress + build ISO
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 60 :: assemble ==='
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    $dst = Join-Path $P.Mount 'PICXY'
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Copy-Item -Path (Join-Path $P.Root 'tweaks\*') -Destination $dst -Recurse -Force
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Dismount-WindowsImage -Path $P.Mount -Discard }
}

$bootWim = Join-Path $P.IsoDir 'sources\boot.wim'
$bootMount = Join-Path $P.Work 'boot'
if (Test-Path $bootMount) { Remove-Item $bootMount -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $bootMount | Out-Null
if (Test-Path $bootWim) { & attrib.exe -R $bootWim | Out-Null }
Log 'injecting $OEM$ / autounattend into boot.wim (index 2 = setup)'
Mount-WindowsImage -ImagePath $bootWim -Index 2 -Path $bootMount | Out-Null
$okBoot = $false
try {
    Copy-Item -Path (Join-Path $P.Oem '$OEM$') -Destination $bootMount -Recurse -Force -ErrorAction SilentlyContinue
    $setupDir = Join-Path $bootMount 'Windows\Setup\Scripts'
    New-Item -ItemType Directory -Force -Path $setupDir | Out-Null
    Copy-Item -Path (Join-Path $P.Oem '$OEM$\$$\Setup\Scripts\SetupComplete.cmd') -Destination $setupDir -Force
    Copy-Item -Path (Join-Path $P.Root 'autounattend.xml') -Destination (Join-Path $bootMount 'autounattend.xml') -Force
    $okBoot = $true
}
finally {
    if ($okBoot) { Dismount-WindowsImage -Path $bootMount -Save -CheckIntegrity | Out-Null } else { Dismount-WindowsImage -Path $bootMount -Discard }
}

Log 'wim -> esd (recovery compression via dism.exe)'
$installEsd = Join-Path $P.IsoDir 'sources\install.esd'
if (Test-Path $installEsd) { Remove-Item $installEsd -Force }
$esdOk = $false
# dism.exe is used instead of Export-WindowsImage: PS DISM cmdlet throws KeyNotFoundException on Recovery compression
$null = & dism.exe /English /Export-Image /SourceImageFile:$($P.BaseWim) /SourceIndex:1 /DestinationImageFile:$($installEsd) /Compress:recovery /CheckIntegrity 2>&1 | Out-String
if ($LASTEXITCODE -eq 0 -and (Test-Path $installEsd)) {
    $esdOk = $true
    Log ('install.esd: ' + [math]::Round((Get-Item $installEsd).Length / 1MB) + ' MB')
} else {
    Warn ('esd export failed (exit ' + $LASTEXITCODE + ') -> falling back to plain install.wim copy')
    if (Test-Path $installEsd) { Remove-Item $installEsd -Force -ErrorAction SilentlyContinue }
    Copy-Item -Path $P.BaseWim -Destination (Join-Path $P.IsoDir 'sources\install.wim') -Force
    Log 'install.wim copied instead of esd'
}

Log 'building ISO with oscdimg'
$adk = @(
    "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe",
    "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\Oscdimg\oscdimg.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
$oscdimg = if ($adk) { $adk } else { 'oscdimg.exe' }

$etfsBoot = Join-Path $P.IsoDir 'boot\etfsboot.com'
$efiBoot  = Join-Path $P.IsoDir 'efi\microsoft\boot\efisys.bin'
$oscdArgs = @('-m', '-o', '-u2', '-udfver102', ('-bootdata:2#p0,e,b' + $etfsBoot + '#pEF,e,b' + $efiBoot), '-lPICXY_OS11', $P.IsoDir, $P.OutIso)
New-Item -ItemType Directory -Force -Path $P.Out | Out-Null
if (Test-Path $P.OutIso) { Remove-Item $P.OutIso -Force }
& $oscdimg @oscdArgs
if ($LASTEXITCODE -ne 0) { throw ('oscdimg failed: ' + $LASTEXITCODE) }
$size = [math]::Round((Get-Item $P.OutIso).Length / 1GB, 2)
Log ('ISO ready: ' + (Split-Path $P.OutIso -Leaf) + ' (' + $size + ' GB)')
if (Test-Path $P.BaseWim) { Remove-Item $P.BaseWim -Force -ErrorAction SilentlyContinue; Log 'base wim deleted (disk freed)' }
Log '=== Phase 60 done ==='
