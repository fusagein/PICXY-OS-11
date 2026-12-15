# PICXY-OS 11 :: phase 60 - inject payload + compress (target < 3 GB) + build ISO
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 60 :: assemble ==='
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    $dst = Join-Path $P.Mount 'PICXY'
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Copy-Item -Path (Join-Path $P.Root 'tweaks\*') -Destination $dst -Recurse -Force
    $regSrc = Join-Path $P.Root 'preset\registry'
    if (Test-Path $regSrc) {
        $regDst = Join-Path $dst 'reg'
        New-Item -ItemType Directory -Force -Path $regDst | Out-Null
        Copy-Item -Path (Join-Path $regSrc '*.reg') -Destination $regDst -Force
        Log ('registry payload copied: ' + @(Get-ChildItem $regDst -Filter *.reg).Count + ' files')
    }
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Dismount-WindowsImage -Path $P.Mount -Discard }
}

# ---- boot.wim: $OEM$ + autounattend --------------------------------------
$bootWim = Join-Path $P.IsoDir 'sources\boot.wim'
$bootMount = Join-Path $P.Work 'boot'
if (Test-Path $bootMount) { Remove-Item $bootMount -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $bootMount | Out-Null
if (Test-Path $bootWim) { & attrib.exe -R $bootWim | Out-Null }
Log ('boot.wim before: ' + [math]::Round((Get-Item $bootWim).Length / 1MB) + ' MB')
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

# ---- install image: LZX max, then LZMS via wimlib if still too big -------
$targetGb = 3.0
if ($env:PICXY_TARGET_ISO_GB) { $targetGb = [double]$env:PICXY_TARGET_ISO_GB }
$targetBytes = [int64]($targetGb * 1073741824)
$sourcesDir = Join-Path $P.IsoDir 'sources'
New-Item -ItemType Directory -Force -Path $sourcesDir | Out-Null
$installWim = Join-Path $sourcesDir 'install.wim'
$installEsd = Join-Path $sourcesDir 'install.esd'
Remove-FileIfExists $installEsd
Remove-FileIfExists $installWim

Log 'exporting single-edition image with LZX (Compress:max)'
$null = & dism.exe /English /Export-Image /SourceImageFile:$($P.BaseWim) /SourceIndex:1 /DestinationImageFile:$installWim /Compress:max /CheckIntegrity 2>&1 | Out-String
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $installWim)) { throw ('LZX export failed: ' + $LASTEXITCODE) }
$wimMB = [math]::Round((Get-Item $installWim).Length / 1MB)
Log ('install.wim (LZX max): ' + $wimMB + ' MB')

function Get-Wimlib {
    $cmd = Get-Command wimlib-imagex.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($cand in @("$env:ProgramData\chocolatey\bin\wimlib-imagex.exe",
                     "$env:ProgramFiles\wimlib\wimlib-imagex.exe",
                     "$env:SystemDrive\ProgramData\chocolatey\lib\wimlib\tools\wimlib-imagex.exe")) {
        if (Test-Path $cand) { return $cand }
    }
    return $null
}

try {
if ((Get-Item $installWim).Length -gt $targetBytes) {
    Log 'over target -> trying LZMS (solid) with wimlib'
    $wimlib = Get-Wimlib
    if (-not $wimlib -and (Get-Command choco.exe -ErrorAction SilentlyContinue)) {
        & choco.exe install wimlib -y --no-progress 2>&1 | Out-String | Write-Host
        $wimlib = Get-Wimlib
    }
    if ($wimlib) {
        $tmpEsd = Join-Path $sourcesDir 'install.esd'
        & $wimlib export $P.BaseWim 1 $tmpEsd --compress=LZMS:100 --solid 2>&1 | Out-String | Write-Host
        if ((Test-Path $tmpEsd) -and (Get-Item $tmpEsd).Length -gt 100MB) {
            Log ('install.esd (LZMS solid): ' + [math]::Round((Get-Item $tmpEsd).Length / 1MB) + ' MB')
            Remove-FileIfExists $installWim
        } else { Warn 'wimlib export failed -> keeping LZX install.wim'; Remove-FileIfExists $tmpEsd }
    } else { Warn 'wimlib unavailable -> keeping LZX install.wim' }
}
} catch { Warn ('LZMS stage failed (non-fatal): ' + $_.Exception.Message) }

# ---- ISO -----------------------------------------------------------------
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
# compat scan lives in appraiserres.dll -- drop it so setup cannot re-evaluate hardware
foreach ($ap in @('sources\appraiserres.dll', 'sources\appraiserd.dll')) {
    $apt = Join-Path $P.IsoDir $ap
    if (Test-Path $apt) {
        try { & attrib.exe -R $apt | Out-Null } catch { }
        Remove-Item -LiteralPath $apt -Force -ErrorAction SilentlyContinue
        if (-not (Test-Path $apt)) { Log ('hardware bypass :: removed ' + $ap) } else { Warn ('could not remove ' + $ap) }
    }
}
Log 'largest files staged for the ISO:'
Get-ChildItem -LiteralPath $P.IsoDir -Recurse -File -ErrorAction SilentlyContinue |
    Sort-Object Length -Descending | Select-Object -First 12 | ForEach-Object {
        Log ('  ' + [math]::Round($_.Length / 1MB) + ' MB  ' + $_.FullName.Substring($P.IsoDir.Length).TrimStart('\'))
    }
$stagedMB = [math]::Round(((Get-ChildItem -LiteralPath $P.IsoDir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1MB)
Log ('staged payload total: ' + $stagedMB + ' MB')
& $oscdimg @oscdArgs
if ($LASTEXITCODE -ne 0) { throw ('oscdimg failed: ' + $LASTEXITCODE) }
$gb = [math]::Round((Get-Item $P.OutIso).Length / 1GB, 2)
$mb = [math]::Round((Get-Item $P.OutIso).Length / 1MB)
Log ('ISO ready: ' + (Split-Path $P.OutIso -Leaf) + ' (' + $gb + ' GB / ' + $mb + ' MB)')
if ($gb -gt 3.0) { Warn ('ISO is above the 3 GB beta target: ' + $gb + ' GB') } else { Log 'ISO is under the 3 GB beta target' }
if (Test-Path $P.BaseWim) { Remove-Item $P.BaseWim -Force -ErrorAction SilentlyContinue; Log 'base wim deleted (disk freed)' }
Log '=== Phase 60 done ==='
