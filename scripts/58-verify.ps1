# PICXY-OS 11 :: phase 58 - acceptance gates (nothing may be left undone silently)
# Rule: if an item is on a remove list it MUST be gone, if it is on a keep list it MUST be there.
# Any failed check throws -> the build stops and the report says exactly what to fix.
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 58 :: verify (acceptance gates) ==='
$report = Join-Path $P.Work 'verify-report.txt'
Mount-PhaseImage $P.BaseWim
$hivesLoaded = $false
try {
    # ------------------------------------------------------------------ 1) optional features
    $rmFeat = @(Get-CfgList 'Remove-Features.txt')
    Log ('verifying ' + $rmFeat.Count + ' optional-feature removals')
    $featLeft = New-Object System.Collections.ArrayList
    foreach ($feat in $rmFeat) {
        $state = 'Absent'
        try {
            $f = Get-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -ErrorAction Stop
            if ($f) { $state = [string]$f.State }
        } catch { $state = 'Absent' }
        $ok = ($state -in @('Absent', 'Disabled', 'DisabledWithPayloadRemoved'))
        if (-not $ok) { [void]$featLeft.Add(($feat + '=' + $state)) }
    }
    Gate-Check 'features removed (Remove-Features.txt)' ($featLeft.Count -eq 0) (($featLeft -join ', '))

    # ------------------------------------------------------------------ 2) features that must stay on
    $keepFeat = @(Get-CfgList 'Keep-Features.txt')
    $keepBad = New-Object System.Collections.ArrayList
    foreach ($feat in $keepFeat) {
        $state = 'Absent'
        try {
            $f = Get-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -ErrorAction Stop
            if ($f) { $state = [string]$f.State }
        } catch { $state = 'Absent' }
        if ($state -ne 'Enabled') { [void]$keepBad.Add(($feat + '=' + $state)) }
    }
    Gate-Check 'protected features enabled (DirectPlay ...)' ($keepBad.Count -eq 0) (($keepBad -join ', '))

    # ------------------------------------------------------------------ 3) appx leftovers
    $rmAppx = @(Get-CfgList 'Remove-Appx.txt')
    if (-not $P.KeepStore) { $rmAppx += @(Get-CfgList 'Remove-Appx-Store.txt') }
    if (-not $P.KeepXbox)  { $rmAppx += @(Get-CfgList 'Remove-Appx-Xbox.txt') }
    $keepAppx = @(Get-CfgList 'Keep-Appx.txt')
    $appxBad = New-Object System.Collections.ArrayList
    foreach ($pkg in @(Get-AppxProvisionedPackage -Path $P.Mount)) {
        $n = $pkg.PackageName
        if (Test-NameMatch $n $keepAppx) { continue }
        if (Test-NameMatch $n $rmAppx) { [void]$appxBad.Add($n) }
    }
    Gate-Check 'appx provisioned packages removed' ($appxBad.Count -eq 0) (($appxBad -join ', '))

    # ------------------------------------------------------------------ 4) paths that must be gone
    $mustBeGone = @(
        'Windows\System32\Recovery\Winre.wim',
        'Windows\System32\Recovery',
        'Program Files\Windows Defender',
        'Program Files\Windows Defender Advanced Threat Protection',
        'Program Files (x86)\Windows Defender',
        'ProgramData\Microsoft\Windows Defender',
        'Windows\System32\smartscreen.exe',
        'Windows\Web\Wallpaper',
        'Windows\System32\hvix64.exe',
        'Windows\System32\hvax64.exe',
        'Windows\System32\hvloader.dll',
        'Windows\System32\WinHvPlatform.dll',
        'Windows\System32\WinHvEmulation.dll',
        'Windows\System32\drivers\winhvr.sys',
        'Windows\System32\drivers\vmbus.sys',
        'Windows\System32\drivers\vmbusr.sys',
        'Windows\System32\vmms.exe',
        'Windows\System32\vmcompute.exe',
        'Windows\System32\WindowsPowerShell\v1.0\Modules\Hyper-V',
        'Windows\SystemApps\Microsoft.Windows.PeopleExperienceHost_cw5n1h2txyewy',
        'Windows\System32\Sysprep\ActionFiles',
        'Windows\WinSxS\Backup',
        'Windows\Panther',
        'Windows\SoftwareDistribution\Download'
    )
    $stillThere = New-Object System.Collections.ArrayList
    foreach ($rel in $mustBeGone) {
        if (Test-Path -LiteralPath (Join-Path $P.Mount $rel)) { [void]$stillThere.Add($rel) }
    }
    Gate-Check 'leftover paths are gone' ($stillThere.Count -eq 0) (($stillThere -join ', '))

    # ------------------------------------------------------------------ 5) protected payload must exist
    $mustExist = @(
        'Windows\Fonts\seguiemj.ttf',
        'Windows\Fonts\malgun.ttf',
        'Windows\System32\SnippingTool.exe',
        'Windows\System32\dwm.exe'
    )
    $missing = New-Object System.Collections.ArrayList
    foreach ($rel in $mustExist) {
        if (-not (Test-Path -LiteralPath (Join-Path $P.Mount $rel))) { [void]$missing.Add($rel) }
    }
    # ScreenSketch (Win+Shift+S) may live in WindowsApps or as the inbox snipping tool
    $sk = @(Get-ChildItem -LiteralPath (Join-Path $P.Mount 'Program Files\WindowsApps') -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like 'Microsoft.ScreenSketch*' })
    Gate-Check 'snipping tool payload present (Win+Shift+S)' ($sk.Count -gt 0 -or (Test-Path (Join-Path $P.Mount 'Windows\System32\SnippingTool.exe'))) 'ScreenSketch not found'
    Gate-Check 'protected files present (emoji/ko fonts, snipping, dwm)' ($missing.Count -eq 0) (($missing -join ', '))

    # ------------------------------------------------------------------ 6) offline registry truth
    Mount-OfflineHives
    $hivesLoaded = $true
    $nt = 'HKLM\PICXY_SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = ''
    $ubr = ''
    $q = & reg.exe query $nt /v CurrentBuild
    if ($LASTEXITCODE -eq 0) { $build = (($q | Select-String 'CurrentBuild').ToString() -split '\s+')[-1] }
    $q = & reg.exe query $nt /v UBR
    if ($LASTEXITCODE -eq 0) { $ubr = (($q | Select-String 'UBR').ToString() -split '\s+')[-1] }
    Gate-Check 'cumulative update applied (22621.2283)' ($build -eq '22621' -and $ubr -eq '2283') ('build=' + $build + ' ubr=' + $ubr)

    $clip = & reg.exe query 'HKLM\PICXY_SOFTWARE\Policies\Microsoft\Windows\System' /v AllowClipboardHistory
    $clipOk = ($LASTEXITCODE -eq 0 -and ($clip -join ' ') -match '0x1')
    Gate-Check 'clipboard history enabled (Win+V)' $clipOk 'AllowClipboardHistory missing'
    $clipSvc = & reg.exe query 'HKLM\PICXY_SYSTEM\CurrentControlSet\Services\cbdhsvc'
    Gate-Check 'clipboard service present (cbdhsvc)' ($LASTEXITCODE -eq 0) 'cbdhsvc gone'

    $cg = & reg.exe query 'HKLM\PICXY_SYSTEM\CurrentControlSet\Control\DeviceGuard' /v EnableVirtualizationBasedSecurity
    $cgOk = ($LASTEXITCODE -ne 0 -or (($cg -join ' ') -match '0x0'))
    Gate-Check 'VBS off (virtualization profile 1)' $cgOk 'VBS still enabled'

    $svcBad = New-Object System.Collections.ArrayList
    foreach ($line in @(Get-CfgList 'Services-Disable.txt')) {
        $parts = $line -split '='
        $svcName = $parts[0].Trim()
        $want = '4'
        if ($parts.Count -gt 1) { $want = $parts[1].Trim() }
        $out = & reg.exe query ('HKLM\PICXY_SYSTEM\CurrentControlSet\Services\' + $svcName) /v Start
        if ($LASTEXITCODE -ne 0) { continue }   # service absent = nothing left to disable
        $val = (($out | Select-String 'Start').ToString() -split '\s+')[-1]
        if ($val -ne ('0x' + [Convert]::ToString([int]$want, 16))) { [void]$svcBad.Add(($svcName + '=' + $val)) }
    }
    Gate-Check 'services disabled (Services-Disable.txt)' ($svcBad.Count -eq 0) (($svcBad -join ', '))

    # ------------------------------------------------------------------ 7) delivery payloads
    $setupCmd = Join-Path $P.Oem '$OEM$\$$\Setup\Scripts\SetupComplete.cmd'
    Gate-Check 'SetupComplete.cmd in the OEM folder' (Test-Path $setupCmd) $setupCmd
    Gate-Check 'autounattend.xml present' (Test-Path (Join-Path $P.Root 'autounattend.xml')) 'autounattend.xml missing'
    $bootWim = Join-Path $P.IsoDir 'sources\boot.wim'
    Gate-Check 'boot.wim prepared' (Test-Path $bootWim) $bootWim
    $themeGate = Join-Path $P.Work 'theme-gate.txt'
    $themeOk = $false
    if (Test-Path $themeGate) {
        $tg = Get-Content $themeGate -Raw
        $themeOk = ($tg -match 'hits=([1-9][0-9]*)')
    }
    Gate-Check 'aero.msstyles patched (theme)' $themeOk 'theme gate marker missing or zero hits'
}
finally {
    if ($hivesLoaded) { try { Dismount-OfflineHives } catch { } }
    try { Dismount-WindowsImage -Path $P.Mount -Discard | Out-Null } catch { Log ('mount already released: ' + $_.Exception.Message) }
}
Gate-Check 'no warnings were logged during the build' ((Get-WarningCount) -eq 0) (($global:PICXY_WARNINGS -join ' | '))
Gate-Report -Path $report
Log '=== Phase 58 done ==='
