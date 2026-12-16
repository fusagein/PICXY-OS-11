# PICXY-OS 11 :: phase 45 - slim (WinRE, leftovers, language payload, ResetBase)
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 45 :: slim / ResetBase ==='
Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    # 1) Recovery image (~450 MB) -------------------------------------------
    $winre = Join-Path $P.Mount 'Windows\System32\Recovery'
    if (Test-Path $winre) {
        Get-ChildItem -LiteralPath $winre -Force -ErrorAction SilentlyContinue | ForEach-Object {
            Log ('winre file: ' + $_.Name + ' (' + [math]::Round($_.Length / 1MB, 1) + ' MB)')
        }
        Remove-DirIfExists $winre
    } else { Log 'no winre present' }

    # 2) Setup / log leftovers ---------------------------------------------
    foreach ($rel in @('Windows\Panther', 'Windows\Logs\CBS', 'Windows\Logs\DISM',
                       'Windows\SoftwareDistribution\Download',
                       'Windows\System32\Sysprep\ActionFiles',
                       'ProgramData\Microsoft\Windows\WER')) {
        Remove-DirIfExists (Join-Path $P.Mount $rel)
    }
    # DISM needs its scratch/Temp trees on the mounted image: empty them, never delete them
    foreach ($rel in @('Windows\Temp', 'Windows\WinSxS\Temp\PendingDeletes',
                       'Windows\WinSxS\Temp\InFlight', 'Windows\WinSxS\Temp\PostIdleTasks')) {
        $full = Join-Path $P.Mount $rel
        if (Test-Path $full) { Get-ChildItem -LiteralPath $full -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
    }
    foreach ($rel in @('Windows\Temp', 'Windows\WinSxS\Temp', 'Windows\WinSxS\Temp\PendingDeletes',
                       'Windows\WinSxS\Temp\InFlight')) {
        $full = Join-Path $P.Mount $rel
        if (-not (Test-Path $full)) { New-Item -ItemType Directory -Force -Path $full | Out-Null; Log ('recreated: ' + $rel) }
    }

    # 3) Font safety net: drop files that survived capability removal -------
    $fontsDir = Join-Path $P.Mount 'Windows\Fonts'
    if (Test-Path $fontsDir) {
        $drop = @(Get-CfgList 'Remove-Fonts.txt')
        $n = 0; $mb = 0
        if ($drop.Count -gt 0) {
            $stems = @($drop | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_) } | Where-Object { $_.Length -ge 5 })
            Get-ChildItem -LiteralPath $fontsDir -File -ErrorAction SilentlyContinue | ForEach-Object {
                $fn = $_.Name.ToLowerInvariant()
                $byName = ($drop -contains $fn)
                $byStem = $false
                if (-not $byName) { foreach ($st in $stems) { if ($fn.StartsWith($st)) { $byStem = $true; break } } }
                if ($byName -or $byStem) {
                    $mb += $_.Length / 1MB
                    Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                    $n++
                }
            }
            Log ('fonts deleted: ' + $n + ' files / ' + [math]::Round($mb, 1) + ' MB')
        }
        # keep-listed families must still exist
        foreach ($must in @('segoeui.ttf', 'seguiemj.ttf', 'seguisym.ttf')) {
            if (-not (Test-Path (Join-Path $fontsDir $must))) { Warn ('expected font missing: ' + $must) }
        }
    }

    # 3b) language payload: keep en-US / en-GB / fa-IR, drop the rest --------
    $keepLocales = @('en-us', 'en-gb', 'fa-ir')
    $locN = 0; $locMb = 0
    foreach ($sub in @('Windows\System32', 'Windows\SysWOW64', 'Windows\PolicyDefinitions')) {
        $dir = Join-Path $P.Mount $sub
        if (-not (Test-Path $dir)) { continue }
        $all = @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue)
        $cands = @($all | Where-Object {
            $n = $_.Name
            ($n -like '??-??' -or $n -like '???-??' -or $n -like '??-????') -and ($keepLocales -notcontains $n.ToLowerInvariant())
        })
        if ($sub -eq 'Windows\System32') { Log ('locale dirs seen: ' + $all.Count + ' / to drop: ' + $cands.Count) }
        foreach ($c in $cands) {
            $full = $c.FullName
            $mb = 0
            try { $mb = [double](Get-ChildItem -LiteralPath $full -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB } catch { $mb = 0 }
            # hardened removal: locale dirs keep TrustedInstaller ACLs + locked attributes,
            # plain Remove-Item never gets them (build-15 proved it: 0 of 40)
            $null = Invoke-Cmd ('attrib -R -H -S "' + $full + '"')
            if (Remove-ForceDir -Path $full) { $locN++; $locMb += $mb }
            else { Warn ('locale kept (locked): ' + $c.Name) }
        }
    }
    Log ('language folders removed: ' + $locN + ' / ' + [math]::Round($locMb, 1) + ' MB')

    # 3d) wallpapers + lock-screen images (ALL of them) ---------------------
    $webMb = 0
    foreach ($rel in @('Windows\Web\Wallpaper', 'Windows\Web\4K', 'Windows\Web\Screen', 'Windows\Web\Screen_BG')) {
        $full = Join-Path $P.Mount $rel
        if (Test-Path $full) {
            try { $webMb += [double](Get-ChildItem -LiteralPath $full -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB } catch { }
            Remove-DirIfExists $full
        }
    }
    Log ('windows backgrounds removed: ' + [math]::Round($webMb, 1) + ' MB')

    # 3e) extra mouse cursors: keep only the stock Aero/standard set ----------
    $cursorDir = Join-Path $P.Mount 'Windows\Cursors'
    $curN = 0; $curMb = 0
    if (Test-Path $cursorDir) {
        Get-ChildItem -LiteralPath $cursorDir -File -ErrorAction SilentlyContinue | ForEach-Object {
            $n = $_.Name.ToLowerInvariant()
            $keepIt = ($n -like 'aero_*') -or ($n -like 'cross_*') -or ($n -like 'beam_*') -or
                      ($n -eq 'pointer.cur') -or ($n -eq 'hand.cur') -or ($n -eq 'no.cur') -or
                      ($n -eq 'move.cur') -or ($n -eq 'link.cur') -or ($n -eq 'pen_r.cur') -or
                      ($n -eq 'help.cur') -or ($n -eq 'work.ani') -or ($n -eq 'busy.ani')
            if (-not $keepIt) {
                $curMb += $_.Length / 1MB
                Clear-Restrictions $_.FullName
                Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                if (Test-Path -LiteralPath $_.FullName) { [void](Remove-ForceDir -Path $_.FullName) }
                if (-not (Test-Path -LiteralPath $_.FullName)) { $curN++ }
                else { Warn ('cursor not deleted: ' + $_.Name) }
            }
        }
    }
    Log ('extra cursors removed: ' + $curN + ' files / ' + [math]::Round($curMb, 1) + ' MB')

    # 3f) Windows Spotlight: payload + system app (root removal) -------------
    foreach ($rel in @('Windows\SystemApps\Microsoft.Windows.ContentDeliveryManager_cw5n1h2txyewy',
                       'ProgramData\Microsoft\Windows\ContentDeliveryManager',
                       'ProgramData\Microsoft\Windows\SystemData')) {
        $full = Join-Path $P.Mount $rel
        if (Test-Path $full) { Remove-DirIfExists $full; Log ('spotlight payload removed: ' + $rel) }
    }

    # 3g) virtualization stack: hypervisor binaries + guest drivers --------
    $hvFiles = @(
        'Windows\System32\hvix64.exe', 'Windows\System32\hvax64.exe',
        'Windows\System32\hvloader.dll', 'Windows\System32\WinHvPlatform.dll',
        'Windows\System32\WinHvEmulation.dll', 'Windows\System32\vmcompute.exe',
        'Windows\System32\vmms.exe', 'Windows\System32\vmwp.exe',
        'Windows\System32\drivers\winhvr.sys', 'Windows\System32\drivers\vmbus.sys',
        'Windows\System32\drivers\vmbusr.sys', 'Windows\System32\drivers\vmbkmcl.sys',
        'Windows\System32\drivers\vmbkmclr.sys', 'Windows\System32\drivers\vmsproxy.sys',
        'Windows\System32\drivers\vmsmp.sys'
    )
    $hvN = 0
    foreach ($rel in $hvFiles) {
        $full = Join-Path $P.Mount $rel
        if (Test-Path $full) {
            if (Remove-ForceDir -Path $full) { $hvN++ }
            else { Warn ('hv binary kept: ' + $rel) }
        }
    }
    foreach ($rel in @('Windows\System32\WindowsPowerShell\v1.0\Modules\Hyper-V',
                       'Windows\System32\WindowsPowerShell\v1.0\Modules\Microsoft.HyperV.PowerShell',
                       'Windows\System32\containers', 'Windows\System32\vmcompute.dll')) {
        Remove-DirIfExists (Join-Path $P.Mount $rel)
    }
    Log ('virtualization binaries removed: ' + $hvN + ' files')

    # 3h) apps the servicing stack refused to unprovision: delete the payload ----
    $forceFile = Join-Path $P.Work 'appx-force.txt'
    if (Test-Path $forceFile) {
        foreach ($name in @(Get-Content $forceFile -Encoding UTF8)) {
            if (-not $name) { continue }
            $short = ($name -split '_')[0]
            foreach ($rel in @(('Windows\SystemApps\' + $name), ('Program Files\WindowsApps\' + $name))) {
                Remove-DirIfExists (Join-Path $P.Mount $rel)
            }
            foreach ($base in @('Windows\SystemApps', 'Program Files\WindowsApps')) {
                Get-ChildItem -LiteralPath (Join-Path $P.Mount $base) -Directory -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -like ($short + '*') } | ForEach-Object { Remove-DirIfExists $_.FullName }
            }
            # provisioned registration: cmdlet (FULL name) -> DISM -> XML inventory
            # -> bounded registry hunt; every step re-verified with phase 58's query
            $q = { @(Get-AppxProvisionedPackage -Path $P.Mount -ErrorAction SilentlyContinue | Where-Object { $_.PackageName -like ($short + '*') }).Count -eq 0 }
            # belt 0: offline cmdlet - -PackageName wants the FULL package name
            # (the short name failed with "The parameter is incorrect")
            $fullPkg = $null
            $hit = @(Get-AppxProvisionedPackage -Path $P.Mount -ErrorAction SilentlyContinue | Where-Object { $_.PackageName -like ($short + '*') } | Select-Object -First 1)
            if ($hit.Count -gt 0) { $fullPkg = $hit[0].PackageName }
            if ($fullPkg) {
                try { Remove-AppxProvisionedPackage -Path $P.Mount -PackageName $fullPkg -ErrorAction Stop | Out-Null; Log ('remove-appxprovisionedpackage ok: ' + $fullPkg) }
                catch { Log ('remove-appx cmdlet fail: ' + $_.Exception.Message) }
            } else { Log ('full package name unresolved for ' + $short) }
            if (& $q) { Log ('provisioned removed: ' + $short) }
            else {
                # belt 1: DISM - show what DISM itself sees, then try remove (operation first)
                $mnt = $P.Mount.TrimEnd('\')
                $g = (& dism.exe ('/Image:' + $mnt) /Get-ProvisionedAppxPackages 2>&1 | Out-String)
                $gHit = @($g -split "`r?`n" | Where-Object { $_ -match 'SecHealth' })
                if ($gHit.Count -gt 0) { foreach ($l in $gHit) { Log ('dism sees: ' + $l.Trim()) } }
                else { Log ('dism does not list the package (or option unsupported on host DISM)') }
                $d = (& dism.exe /Remove-ProvisionedPackage ('/Image:' + $mnt) ('/PackageName:' + $fullPkg) 2>&1 | Out-String)
                Log ('dism remove-provisioned: ' + (($d -replace '\s+', ' ').Trim()))
                if (& $q) { Log ('provisioned removed (dism): ' + $short) }
                else {
                    # belt 2: inventory EVERY AppxProvisioning.xml in the image; strip
                    # structure-agnostically when the target string is present
                    $hits = @(Get-ChildItem -Path $P.Mount -Filter 'AppxProvisioning.xml' -File -Recurse -Depth 8 -ErrorAction SilentlyContinue)
                    foreach ($f in $hits) {
                        $rel = $f.FullName.Substring($P.Mount.Length)
                        try {
                            $raw = Get-Content -LiteralPath $f.FullName -Raw
                            $has = $raw.IndexOf('SecHealth', [System.StringComparison]::OrdinalIgnoreCase) -ge 0
                            [xml]$doc = $raw
                            $names = @()
                            foreach ($n in @($doc.SelectNodes("//*[local-name()='PackageName' or local-name()='PackageFamilyName']"))) { if ($n.InnerText) { $names += $n.InnerText } }
                            foreach ($n in @($doc.SelectNodes("//*[local-name()='Package']/@FamilyName"))) { if ($n.Value) { $names += $n.Value } }
                            Log ('apx inventory: ' + $rel + ' :: entries=' + $names.Count + ' :: hasSecHealth=' + $has)
                            if ($names.Count -gt 0) { Log ('apx sample: ' + (($names | Select-Object -First 4) -join ' | ')) }
                            if ($has -and $f.FullName -notmatch '\\WinSxS\\') {
                                $stripped = 0
                                # 1) containers: any *Package* element whose text/attrs reference the target
                                foreach ($pkg in @($doc.SelectNodes('//*'))) {
                                    if ($pkg.LocalName -notmatch 'Package$') { continue }
                                    $ref = [string]$pkg.InnerText
                                    if ($pkg.HasAttributes) { foreach ($a in $pkg.Attributes) { $ref += ' ' + $a.Value } }
                                    if (($ref -like ('*' + $short + '*')) -or ($ref -like '*SecHealthUI*')) {
                                        if ($pkg.ParentNode -and $pkg.ParentNode.NodeType -eq [System.Xml.XmlNodeType]::Element) {
                                            [void]$pkg.ParentNode.RemoveChild($pkg); $stripped++
                                        }
                                    }
                                }
                                # 2) bare leaf entries: <PackageName>/<PackageFamilyName> text match -> drop the leaf
                                foreach ($n in @($doc.SelectNodes("//*[local-name()='PackageName' or local-name()='PackageFamilyName']"))) {
                                    if ($n.ParentNode -and ($n.InnerText -like ('*' + $short + '*') -or $n.InnerText -like '*SecHealthUI*')) { [void]$n.ParentNode.RemoveChild($n); $stripped++ }
                                }
                                if ($stripped -gt 0) { $doc.Save($f.FullName); Log ('apx entries stripped: ' + $stripped + ' @ ' + $rel) }
                                else {
                                    $idx = $raw.IndexOf('SecHealth', [System.StringComparison]::OrdinalIgnoreCase)
                                    if ($idx -ge 0) {
                                        $s0 = [Math]::Max(0, $idx - 150)
                                        Log ('apx ctx: ' + $rel + ' :: ' + (($raw.Substring($s0, [Math]::Min(340, $raw.Length - $s0))) -replace '\s+', ' '))
                                    }
                                    Log ('apx zero-match: ' + $rel)
                                }
                            } elseif ($has) { Log ('apx strip skipped (component store copy): ' + $rel) }
                        } catch { Log ('apx inventory failed @ ' + $rel + ': ' + $_.Exception.Message) }
                    }
                    if (& $q) { Log ('provisioned removed (xml): ' + $short) }
                    else {
                        # belt 3: registry hunt. WRITES via reg.exe ONLY - PowerShell
                        # provider writes (Remove-Item on HKLM:\PICXY_*) pin the loaded
                        # hive file and that blocks the WIM dismount at phase end.
                        $mountedHere = $false
                        if (-not (Test-Path 'HKLM:\PICXY_SOFTWARE')) { Mount-OfflineHives; $mountedHere = $true }
                        # NOTE: Invoke-Cmd flattens newlines (joins with spaces), which broke
                        # line parsing in build-27 -> call reg.exe directly with EAP lowered
                        $prevE = $ErrorActionPreference
                        $ErrorActionPreference = 'Continue'
                        try { $rq = (& reg.exe query 'HKLM\PICXY_SOFTWARE' /f $short /k /s 2>&1 | Out-String) } catch { $rq = '' }
                        finally { $ErrorActionPreference = $prevE }
                        $deleted = 0
                        foreach ($l in @($rq -split "`r?`n")) {
                            if ($l -match 'HKEY_LOCAL_MACHINE' -and $l -match 'SecHealthUI') {
                                $kr = ($l.Trim() -replace '^HKEY_LOCAL_MACHINE', 'HKLM')
                                $rc = Invoke-RegExe @('delete', $kr, '/f')
                                if ($rc -eq 0) { $deleted++; Log ('appx reg key deleted: ' + $kr) }
                                else { Log ('appx reg delete rc=' + $rc + ' (parent likely gone): ' + $kr) }
                            }
                        }
                        # data hunt: values whose DATA contains the target (keys may hold it as value data)
                        try { $rd = (& reg.exe query 'HKLM\PICXY_SOFTWARE' /f $short /d /s 2>&1 | Out-String) } catch { $rd = '' }
                        finally { $ErrorActionPreference = $prevE }
                        $curKey = ''
                        foreach ($l in @($rd -split "`r?`n")) {
                            if ($l -match '^HKEY_LOCAL_MACHINE') { $curKey = ($l.Trim() -replace '^HKEY_LOCAL_MACHINE', 'HKLM') }
                            elseif ($curKey -and $l -match 'SecHealthUI' -and $l -notmatch 'End of search') {
                                $toks = @($l.Trim() -split '\s{2,}')
                                if ($toks.Count -ge 1 -and $toks[0]) {
                                    $rcv = Invoke-RegExe @('delete', $curKey, '/v', $toks[0], '/f')
                                    if ($rcv -eq 0) { $deleted++; Log ('appx reg value deleted: ' + $curKey + ' :: ' + $toks[0]) }
                                    else { Log ('appx reg value delete rc=' + $rcv + ': ' + $toks[0]) }
                                }
                            }
                        }
                        Log ('appx reg hunt deleted=' + $deleted)
                        # unload hives BEFORE the cmdlet re-query: Get-AppxProvisionedPackage
                        # opens the hive files and waits/fails (~60s) while they are loaded
                        if ($mountedHere) {
                            [gc]::Collect(); [gc]::WaitForPendingFinalizers()
                            foreach ($i in 1..3) {
                                try { Dismount-OfflineHives } catch { Log ('hive dismount try' + $i + ': ' + $_.Exception.Message) }
                                if (-not (Test-Path 'HKLM:\PICXY_SOFTWARE')) { break }
                                Start-Sleep -Seconds 3
                            }
                            Log ('hives unloaded: ' + (-not (Test-Path 'HKLM:\PICXY_SOFTWARE')))
                        }
                        if (& $q) { Log ('provisioned removed (reg): ' + $short) }
                        else { Log ('provisioned STILL present after all belts: ' + $short) }
                    }
                }
            }
            Log ('forced appx payload removed: ' + $short)
        }
    }

    # 4) Component store: superseded components + payload ------------------
    $scratch = Join-Path $P.Work 'scratch'
    New-Item -ItemType Directory -Force -Path $scratch | Out-Null
    Log 'DISM StartComponentCleanup /ResetBase (long step)'
    $out = & dism.exe /English /Image:$($P.Mount) /Cleanup-Image /StartComponentCleanup /ResetBase /ScratchDir:$scratch 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) { Log 'ResetBase OK' } else { Warn ('ResetBase exit ' + $LASTEXITCODE); Log $out }
    Remove-DirIfExists $scratch
    # ResetBase RECREATES WinSxS\Backup -> clean only AFTER it runs
    foreach ($rel in @('Windows\WinSxS\Backup', 'Windows\WinSxS\ManifestCache')) {
        Remove-DirIfExists (Join-Path $P.Mount $rel)
    }

    # 5) component payload: preset level-0 root removals (Remove-Payloads.txt) ----
    $payloads = @(Get-CfgList 'Remove-Payloads.txt')
    Log ('component payload entries: ' + $payloads.Count)
    $payN = 0; $payMb = 0.0; $payAbsent = 0
    foreach ($rel in $payloads) {
        $hits = @(Get-ImagePayloadMatches $rel)
        if ($hits.Count -eq 0) { $payAbsent++; continue }
        Log ('payload present: ' + $rel + ' (' + $hits.Count + ')')
        foreach ($h in $hits) {
            if (-not $h -or -not $h.FullName) { Warn ('payload match was not a filesystem item: ' + $rel); continue }
            $res = Remove-ImagePayloadItem $h
            if ($res.Ok) {
                $payN++; $payMb += $res.MB
                Log ('payload removed: ' + $rel + ' (' + [math]::Round($res.MB, 1) + ' MB)')
            } else {
                Warn ('payload not deleted: ' + $h.FullName)
            }
        }
    }
    Log ('payload pruned: ' + $payN + ' items / ' + [math]::Round($payMb, 1) + ' MB; absent entries: ' + $payAbsent)
    $ok = $true
}
finally {
    [gc]::Collect(); [gc]::WaitForPendingFinalizers()
    if ($ok) { Save-PhaseImage } else { Log 'phase failed -> discard'; Dismount-WindowsImage -Path $P.Mount -Discard }
}
Log ('base wim after slim: ' + [math]::Round((Get-Item $P.BaseWim).Length / 1MB) + ' MB')
Log '=== Phase 45 done ==='
