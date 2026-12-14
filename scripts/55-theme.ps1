# PICXY-OS 11 :: phase 55 - monochrome theme (msstyles colour patch + SecureUxTheme hooks)
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 55 :: theme ==='

# ---- 1) secureUxTheme payload (in-memory signature bypass, no driver) ----
$sutUrl  = 'https://github.com/namazso/SecureUxTheme/releases/download/v4.0.0/SecureUxTheme_x64.msi'
$sutWork = Join-Path $P.Work 'sut'
New-Item -ItemType Directory -Force -Path $sutWork | Out-Null
$msi = Join-Path $sutWork 'SecureUxTheme_x64.msi'
$sutDll = $null
$sutDllName = 'SecureUxTheme.dll'
try {
    if (-not (Test-Path $msi)) { Invoke-WebRequest -Uri $sutUrl -OutFile $msi -UseBasicParsing }
    if ((Get-Item $msi).Length -gt 100KB) {
        $ex = Join-Path $sutWork 'extract'
        if (Test-Path $ex) { Remove-Item $ex -Recurse -Force -ErrorAction SilentlyContinue }
        New-Item -ItemType Directory -Force -Path $ex | Out-Null
        $proc = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/a', ('"' + $msi + '"'), '/qn', ('TARGETDIR="' + $ex + '"')) -Wait -PassThru
        Log ('msiexec /a exit ' + $proc.ExitCode)
        $sutDll = Get-ChildItem -Path $ex -Recurse -Filter 'SecureUxTheme*.dll' -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 1
        if ($sutDll) { Log ('SecureUxTheme dll: ' + $sutDll.Name + ' (' + $sutDll.Length + ' bytes)') }
        $sutDllName = if ($sutDll) { $sutDll.Name } else { 'SecureUxTheme.dll' }
    }
} catch { Warn ('SecureUxTheme download failed: ' + $_.Exception.Message) }
if (-not $sutDll) { Warn 'SecureUxTheme payload unavailable -> theme hooks will be skipped' }

Mount-PhaseImage $P.BaseWim
$ok = $false
try {
    # ---- 2) copy payload + IFEO hooks ----
    try {
    $hooks = ($env:PICXY_ENABLE_THEME_HOOKS -ne 'false')
    if ($sutDll -and $hooks) {
        $sys32 = Join-Path $P.Mount 'Windows\System32'
        # payload ships as SecureUxTheme4.dll: keep the original name (VerifierDlls must match it)
        # and drop a generic copy as well so either name resolves
        Copy-Item $sutDll.FullName (Join-Path $sys32 $sutDllName) -Force
        Copy-Item $sutDll.FullName (Join-Path $sys32 'SecureUxTheme.dll') -Force
        Log ('SecureUxTheme payload copied: ' + $sutDllName + ' + SecureUxTheme.dll')

        $hiveSw = 'HKLM\PICXY_SOFTWARE'
        $reloaded = $false
        $code = Invoke-RegExe (@('load', $hiveSw, (Join-Path $P.Mount 'Windows\System32\config\SOFTWARE')))
        if ($code -eq 0) { $reloaded = $true; Log 'SOFTWARE hive loaded for IFEO' } else { Warn ('SOFTWARE hive load failed: ' + $code) }
        if ($reloaded) {
            foreach ($exe in @('winlogon.exe', 'LogonUI.exe', 'explorer.exe', 'SystemSettings.exe')) {
                $key = $hiveSw + '\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\' + $exe
                $null = Invoke-RegExe (@('add', $key, '/v', 'VerifierDlls', '/t', 'REG_SZ', '/d', $sutDllName, '/f'))
                $null = Invoke-RegExe (@('add', $key, '/v', 'GlobalFlag', '/t', 'REG_DWORD', '/d', '0x100', '/f'))
                Log ('IFEO hook: ' + $exe)
            }
            [gc]::Collect(); [gc]::WaitForPendingFinalizers(); Start-Sleep -Milliseconds 400
            $un = $false
            for ($i = 0; $i -lt 12 -and -not $un; $i++) {
                if ((Invoke-RegExe (@('unload', $hiveSw))) -eq 0) { $un = $true } else { [gc]::Collect(); Start-Sleep -Seconds 2 }
            }
            if ($un) { Log 'SOFTWARE hive unloaded' } else { Warn 'SOFTWARE hive unload failed' }
        }
    } else {
        Log 'theme hooks disabled or payload missing -> registry colours only'
    }
    } catch { Warn ('IFEO hook stage failed (non-fatal): ' + $_.Exception.Message) }

    # ---- 3) aero.msstyles colour patch (stock blues -> PICXY grayscale) ----
    try {
    $themeDir = Join-Path $P.Mount 'Windows\Resources\Themes\aero'
    $msstyle  = Join-Path $themeDir 'aero.msstyles'
    if (Test-Path $msstyle) {
        $stock = Join-Path $themeDir 'aero.msstyles.stock'
        if (-not (Test-Path $stock)) { Copy-Item $msstyle $stock -Force; Log 'stock style backed up (aero.msstyles.stock)' }

        $bytes = [IO.File]::ReadAllBytes($msstyle)
        # COLORREF little-endian: R,G,B,00
        $map = [ordered]@{
            # light accents -> main white #F4F4F0
            'F5,99,28,00' = 'F0,F4,F4,00'   # 2899F5
            'FF,C2,4C,00' = 'F0,F4,F4,00'   # 4CC2FF
            'FF,CD,60,00' = 'F0,F4,F4,00'   # 60CDFF
            'FF,EB,99,00' = 'F0,F4,F4,00'   # 99EBFF
            # mid accents -> soft white #E3E3DC
            'D4,78,00,00' = 'DC,E3,E3,00'   # 0078D4
            'C0,67,00,00' = 'DC,E3,E3,00'   # 0067C0
            'B8,5F,00,00' = 'DC,E3,E3,00'   # 005FB8
            'BE,6E,10,00' = 'DC,E3,E3,00'   # 106EBE
            'BD,6C,0F,00' = 'DC,E3,E3,00'   # 0F6CBD
            'D8,88,2B,00' = 'DC,E3,E3,00'   # 2B88D8
            # dark accents -> mid gray #9A9A95
            '9E,5A,00,00' = '95,9A,9A,00'   # 005A9E
            '8C,4E,00,00' = '95,9A,9A,00'   # 004E8C
            'C4,6F,1A,00' = '95,9A,9A,00'   # 1A6FC4
            'C3,B7,00,00' = '95,9A,9A,00'   # 00B7C3
        }
        $total = 0
        foreach ($pat in $map.Keys) {
            $find = [byte[]]($pat.Split(',') | ForEach-Object { [Convert]::ToByte($_, 16) })
            $repl = [byte[]]($map[$pat].Split(',') | ForEach-Object { [Convert]::ToByte($_, 16) })
            $hits = 0
            $limit = $bytes.Length - $find.Length
            for ($i = 0; $i -le $limit; $i++) {
                if ($bytes[$i] -ne $find[0]) { continue }
                $match = $true
                for ($j = 1; $j -lt $find.Length; $j++) { if ($bytes[$i + $j] -ne $find[$j]) { $match = $false; break } }
                if ($match) {
                    for ($j = 0; $j -lt $repl.Length; $j++) { $bytes[$i + $j] = $repl[$j] }
                    $hits++; $total++
                }
            }
            if ($hits -gt 0) { Log ('msstyles colour ' + $pat + ' -> ' + $map[$pat] + '  (' + $hits + ' hits)') }
        }
        if ($total -gt 0) {
            [IO.File]::WriteAllBytes($msstyle, $bytes)
            Log ('aero.msstyles patched: ' + $total + ' colour entries')
        } else { Warn 'no accent colour found in aero.msstyles (build may already differ)' }

        # stale glyph cache must go, otherwise old colours survive
        foreach ($rel in @('VSCache', 'DarkMode\VSCache')) {
            Remove-DirIfExists (Join-Path $themeDir $rel)
        }
    } else { Warn 'aero.msstyles not found' }
    } catch { Warn ('msstyles patch failed (non-fatal): ' + $_.Exception.Message) }

    # ---- 4) rollback helper inside the image ----
    try {
    $picxy = Join-Path $P.Mount 'PICXY'
    New-Item -ItemType Directory -Force -Path $picxy | Out-Null
    @'
@echo off
rem PICXY-OS 11 :: restore stock theme + drop SecureUxTheme hooks
copy /y "%WINDIR%\Resources\Themes\aero\aero.msstyles.stock" "%WINDIR%\Resources\Themes\aero\aero.msstyles"
for %%E in (winlogon.exe LogonUI.exe explorer.exe SystemSettings.exe) do (
  reg delete "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\%%E" /v VerifierDlls /f >nul 2>&1
  reg delete "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\%%E" /v GlobalFlag /f >nul 2>&1
)
echo Theme restored. Restart to apply.
pause
'@ | Set-Content -Path (Join-Path $picxy 'theme-rollback.cmd') -Encoding ASCII
    Log 'rollback helper written: C:\PICXY\theme-rollback.cmd'
    } catch { Warn ('rollback helper failed (non-fatal): ' + $_.Exception.Message) }
    $ok = $true
}
finally {
    if ($ok) { Save-PhaseImage } else { Log 'phase failed -> discard'; Dismount-WindowsImage -Path $P.Mount -Discard }
}
Log '=== Phase 55 done ==='
