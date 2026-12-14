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
                       'Windows\Temp', 'Windows\SoftwareDistribution\Download',
                       'Windows\WinSxS\Temp', 'Windows\System32\Sysprep\ActionFiles',
                       'ProgramData\Microsoft\Windows\WER')) {
        Remove-DirIfExists (Join-Path $P.Mount $rel)
    }

    # 3) Font safety net: drop files that survived capability removal -------
    $fontsDir = Join-Path $P.Mount 'Windows\Fonts'
    if (Test-Path $fontsDir) {
        $drop = @(Get-CfgList 'Remove-Fonts.txt')
        $n = 0; $mb = 0
        if ($drop.Count -gt 0) {
            Get-ChildItem -LiteralPath $fontsDir -File -ErrorAction SilentlyContinue | ForEach-Object {
                if ($drop -contains $_.Name.ToLowerInvariant()) {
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

    # 4) Component store: superseded components + payload ------------------
    $scratch = Join-Path $P.Work 'scratch'
    New-Item -ItemType Directory -Force -Path $scratch | Out-Null
    Log 'DISM StartComponentCleanup /ResetBase (long step)'
    $out = & dism.exe /English /Image:$($P.Mount) /Cleanup-Image /StartComponentCleanup /ResetBase /ScratchDir:$scratch 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) { Log 'ResetBase OK' } else { Warn ('ResetBase exit ' + $LASTEXITCODE); Log $out }
    Remove-DirIfExists $scratch
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Log 'phase failed -> discard'; Dismount-WindowsImage -Path $P.Mount -Discard }
}
Log ('base wim after slim: ' + [math]::Round((Get-Item $P.BaseWim).Length / 1MB) + ' MB')
Log '=== Phase 45 done ==='
