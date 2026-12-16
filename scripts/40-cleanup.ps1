# PICXY-OS 11 :: phase 40 - strip appx + capabilities + packages + system apps
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 40 :: strip content ==='
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    # record base presence of protected files (truth for the phase-58 gates)
    foreach ($probe in @('Windows\System32\SnippingTool.exe', 'Windows\System32\dwm.exe', 'Windows\Fonts\seguiemj.ttf')) {
        Log ('base probe: ' + $probe + ' = ' + (Test-Path (Join-Path $P.Mount $probe)))
    }
    $patterns = @()
    $patterns += Get-CfgList 'Remove-Appx.txt'
    if (-not $P.KeepStore) { $patterns += Get-CfgList 'Remove-Appx-Store.txt' }
    if (-not $P.KeepXbox)  { $patterns += Get-CfgList 'Remove-Appx-Xbox.txt' }

    $keepAppx = @(Get-CfgList 'Keep-Appx.txt')
    Log ('protected appx (never removed): ' + $keepAppx.Count)
    $script:AppxForce = New-Object System.Collections.ArrayList
    $prov = @(Get-AppxProvisionedPackage -Path $P.Mount)
    Log ('provisioned appx found: ' + $prov.Count)
    $removed = 0
    foreach ($pkg in $prov) {
        $name = $pkg.PackageName
        if (Test-NameMatch $name $keepAppx) { Log ('appx kept (protected): ' + $name); continue }
        if (Test-NameMatch $name $patterns) {
            try {
                Remove-AppxProvisionedPackage -Path $P.Mount -PackageName $name -ErrorAction Stop | Out-Null
                Log ('appx removed: ' + $name)
                $removed++
            } catch {
                # servicing rejects some inbox apps (SecHealthUI etc.) - do not leave them behind:
                # remember them and let phase 45 delete the payload directly, then verify it is gone
                Log ('appx rejected by servicing, forcing payload removal: ' + $name + ' :: ' + $_.Exception.Message)
                [void]$script:AppxForce.Add($name)
            }
        }
    }
    Log ('appx removed total: ' + $removed)
    if ($script:AppxForce.Count -gt 0) {
        Set-Content -Path (Join-Path $P.Work 'appx-force.txt') -Value @($script:AppxForce) -Encoding UTF8
        Log ('appx forced-removal queue: ' + $script:AppxForce.Count)
    }

    foreach ($token in (Get-CfgList 'Remove-Capabilities.txt')) {
        $cands = @(Get-WindowsCapability -Path $P.Mount | Where-Object { $_.Name -like ('*' + $token + '*') -and $_.State -eq 'Installed' })
        foreach ($c in $cands) {
            try {
                Remove-WindowsCapability -Path $P.Mount -Name $c.Name -ErrorAction Stop | Out-Null
                Log ('capability removed: ' + $c.Name)
            } catch { Warn ('capability failed: ' + $c.Name + ' :: ' + $_.Exception.Message) }
        }
    }

    # ===== optional features removed at the root (level-0 safe list) =====
    $keepFeatSet = @(Get-CfgList 'Keep-Features.txt' | ForEach-Object { $_.ToLowerInvariant() })
    $rmFeat = @(Get-CfgList 'Remove-Features.txt')
    Log ('features to remove (root): ' + $rmFeat.Count)
    foreach ($feat in $rmFeat) {
        if ($keepFeatSet -contains $feat.ToLowerInvariant()) { Log ('feature kept (protected): ' + $feat); continue }
        try {
            $st = Get-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -ErrorAction Stop
            if ($null -eq $st) { Warn ('feature not found: ' + $feat); continue }
            Disable-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -Remove -NoRestart -ErrorAction Stop | Out-Null
            Log ('feature removed: ' + $feat)
        } catch { Warn ('feature remove failed: ' + $feat + ' :: ' + $_.Exception.Message) }
    }

    # ===== optional features that MUST stay --------------
    $keepFeat = @(Get-CfgList 'Keep-Features.txt')
    Log ('protected features (kept enabled): ' + ($keepFeat -join ', '))
    foreach ($feat in $keepFeat) {
        try {
            $st = Get-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -ErrorAction Stop
            if ($st.State -ne 'Enabled') {
                Enable-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -All -NoRestart -ErrorAction Stop | Out-Null
                Log ('feature enabled: ' + $feat)
            } else { Log ('feature already enabled: ' + $feat) }
            $after = Get-WindowsOptionalFeature -Path $P.Mount -FeatureName $feat -ErrorAction SilentlyContinue
            Log ('feature state: ' + $feat + ' = ' + $after.State)
        } catch { Warn ('feature keep failed: ' + $feat + ' :: ' + $_.Exception.Message) }
    }

    $tokens = Get-CfgList 'Remove-Package-Tokens.txt'
    $whitelist = Get-CfgList 'Remove-Package-Whitelist.txt'
    $allPkgs = @(Get-WindowsPackage -Path $P.Mount | Where-Object { $_.PackageState -in @('Installed', 'InstallPending', 'Staged') })
    Log ('DISM packages found: ' + $allPkgs.Count)
    foreach ($pkg in $allPkgs) {
        $name = $pkg.PackageName
        $up = $name.ToUpperInvariant()
        $skip = $false
        foreach ($w in $whitelist) { if ($up.Contains($w.ToUpperInvariant())) { $skip = $true; break } }
        if ($skip) { continue }
        foreach ($t in $tokens) {
            if ($up.Contains($t.ToUpperInvariant())) {
                try {
                    Remove-WindowsPackage -Path $P.Mount -PackageName $name -NoRestart -ErrorAction Stop | Out-Null
                    Log ('package removed: ' + $name)
                } catch { Warn ('package failed: ' + $name + ' :: ' + $_.Exception.Message) }
                break
            }
        }
    }

    $sysApps = Join-Path $P.Mount 'Windows\SystemApps'
    if (Test-Path $sysApps) {
        foreach ($pat in (Get-CfgList 'SystemApps-Remove.txt')) {
            Get-ChildItem -LiteralPath $sysApps -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like $pat } |
                ForEach-Object { Remove-DirIfExists $_.FullName }
        }
    }

    # ---- inventory for the next component-mapping pass (copied to out/ in phase 70) ----
    try {
        $invDir = Join-Path $P.Work 'inventory'
        New-Item -ItemType Directory -Force -Path $invDir | Out-Null
        @(Get-WindowsPackage -Path $P.Mount | ForEach-Object { $_.PackageName }) |
            Set-Content -Path (Join-Path $invDir 'packages.txt') -Encoding UTF8
        @(Get-WindowsCapability -Path $P.Mount | ForEach-Object { $_.Name + ' | ' + $_.State }) |
            Set-Content -Path (Join-Path $invDir 'capabilities.txt') -Encoding UTF8
        @(Get-AppxProvisionedPackage -Path $P.Mount | ForEach-Object { $_.PackageName }) |
            Set-Content -Path (Join-Path $invDir 'appx.txt') -Encoding UTF8
        @(Get-WindowsOptionalFeature -Path $P.Mount | ForEach-Object { $_.FeatureName + ' | ' + $_.State }) |
            Set-Content -Path (Join-Path $invDir 'features.txt') -Encoding UTF8
        Log ('inventory dumped: packages/capabilities/appx/features -> ' + $invDir)
    } catch { Log ('inventory dump skipped: ' + $_.Exception.Message) }
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Log 'phase failed -> discard'; Dismount-WindowsImage -Path $P.Mount -Discard }
}
Log '=== Phase 40 done ==='
