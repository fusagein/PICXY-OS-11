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

        try { & attrib.exe -R $msstyle | Out-Null } catch { }
        try { (Get-Item $msstyle).IsReadOnly = $false } catch { }
        $bytes = [IO.File]::ReadAllBytes($msstyle)
        # .msstyles keeps colours as BGR(A): 3-byte triple + 00/FF alpha.
        # A 3-byte scan is endian-safe and does not depend on the alpha byte.
        $map = @(
            @{ S = 'F5,99,28'; N = 'F0,F4,F4' },   # #2899F5 -> #F4F4F0
            @{ S = 'FF,C2,4C'; N = 'F0,F4,F4' },   # #4CC2FF
            @{ S = 'FF,CD,60'; N = 'F0,F4,F4' },   # #60CDFF
            @{ S = 'FF,EB,99'; N = 'F0,F4,F4' },   # #99EBFF
            @{ S = 'D4,78,00'; N = 'DC,E3,E3' },   # #0078D4 -> #E3E3DC
            @{ S = 'C0,67,00'; N = 'DC,E3,E3' },   # #0067C0
            @{ S = 'B8,5F,00'; N = 'DC,E3,E3' },   # #005FB8
            @{ S = 'BE,6E,10'; N = 'DC,E3,E3' },   # #106EBE
            @{ S = 'BD,6C,0F'; N = 'DC,E3,E3' },   # #0F6CBD
            @{ S = 'D8,88,2B'; N = 'DC,E3,E3' },   # #2B88D8
            @{ S = '9E,5A,00'; N = '95,9A,9A' },   # #005A9E -> #9A9A95
            @{ S = '8C,4E,00'; N = '95,9A,9A' },   # #004E8C
            @{ S = 'C4,6F,1A'; N = '95,9A,9A' },   # #1A6FC4
            @{ S = 'C3,B7,00'; N = '95,9A,9A' },   # #00B7C3
            @{ S = 'FF,8C,00'; N = 'DC,E3,E3' },   # #008CFF
            @{ S = '7A,00,00'; N = '95,9A,9A' }    # #00007A
        )
        $toBytes = { param($csv) [byte[]]($csv.Split(',') | ForEach-Object { [Convert]::ToByte($_, 16) }) }
        $total = 0
        foreach ($e in $map) {
            $find = & $toBytes $e.S
            $repl = & $toBytes $e.N
            $hits = 0
            $idx = 0
            $max = $bytes.Length - 3
            while ($idx -le $max) {
                $hit = [Array]::IndexOf($bytes, $find[0], $idx)
                if ($hit -lt 0 -or $hit -gt $max) { break }
                if ($bytes[$hit + 1] -eq $find[1] -and $bytes[$hit + 2] -eq $find[2]) {
                    $next = 0
                    if (($hit + 3) -le ($bytes.Length - 1)) { $next = $bytes[$hit + 3] }
                    if ($next -eq 0 -or $next -eq 255) {
                        $bytes[$hit] = $repl[0]; $bytes[$hit + 1] = $repl[1]; $bytes[$hit + 2] = $repl[2]
                        $hits++
                    }
                }
                $idx = $hit + 1
            }
            if ($hits -gt 0) { Log ('msstyles ' + $e.S + ' -> ' + $e.N + ' (' + $hits + ' hits)') }
            $total += $hits
        }
        # diagnostic: which blue-dominant colours actually exist in this build?
        # (C# scan: 10 MB byte array in ~100 ms instead of minutes of PowerShell loops)
        try {
            if (-not ('PicxyScan' -as [type])) {
                Add-Type -TypeDefinition @"
using System; using System.Collections.Generic; using System.Linq;
public static class PicxyScan {
    public static string[] TopBlues(byte[] b, int n) {
        var d = new Dictionary<int, int>();
        for (int i = 0; i + 2 < b.Length; i++) {
            int bl = b[i], g = b[i + 1], r = b[i + 2];
            if (bl > 110 && (bl - r) > 45 && (bl - g) > 25) {
                int k = (bl << 16) | (g << 8) | r;
                int c; d.TryGetValue(k, out c); d[k] = c + 1;
            }
        }
        return d.OrderByDescending(x => x.Value).Take(n)
                .Select(x => string.Format("{0:X2},{1:X2},{2:X2} x{3}",
                        (x.Key >> 16) & 0xFF, (x.Key >> 8) & 0xFF, x.Key & 0xFF, x.Value))
                .ToArray();
    }
}
"@ -ErrorAction Stop
            }
            foreach ($line in [PicxyScan]::TopBlues($bytes, 12)) { Log ('blue present: ' + $line) }
        } catch { Warn ('palette scan failed: ' + $_.Exception.Message) }

        if ($total -gt 0) {
            $written = $false
            for ($attempt = 1; $attempt -le 3 -and -not $written; $attempt++) {
                $stage = 'attrs'
                try {
                    # WIM mounts keep image ACLs; re-clear on every attempt
                    Clear-Restrictions $msstyle
                    try { & attrib.exe -R -H -S $msstyle 2>$null | Out-Null } catch { }
                    try { (Get-Item $msstyle).IsReadOnly = $false } catch { }
                    $stage = 'write-tmp'
                    $tmp = $msstyle + '.picxy'
                    [IO.File]::WriteAllBytes($tmp, $bytes)
                    $stage = 'replace'
                    # delete-then-move: Move-Item -Force cannot replace a
                    # read-only/ACL'd destination ("file already exists")
                    if ([IO.File]::Exists($msstyle)) {
                        try {
                            [IO.File]::Delete($msstyle)
                            [IO.File]::Move($tmp, $msstyle)
                        } catch {
                            # delete still blocked -> overwrite the content in
                            # place (needs write-data only, no delete right)
                            $stage = 'replace-inplace'
                            [IO.File]::WriteAllBytes($msstyle, $bytes)
                            try { [IO.File]::Delete($tmp) } catch { }
                        }
                    } else {
                        [IO.File]::Move($tmp, $msstyle)
                    }
                    $written = $true
                } catch {
                    Log ('msstyles write attempt ' + $attempt + ' failed [' + $stage + ']: ' + $_.Exception.Message)
                    Clear-Restrictions $msstyle
                    try { [IO.File]::Delete($msstyle + '.picxy') } catch { }
                    Start-Sleep -Milliseconds 500
                }
            }
            if (-not $written) { throw 'aero.msstyles could not be written after 3 attempts' }
            Log ('aero.msstyles patched: ' + $total + ' colour entries')
        } else { throw 'no accent colour found in aero.msstyles' }

        # stale glyph cache must go, otherwise old colours survive
        foreach ($rel in @('VSCache', 'DarkMode\VSCache')) {
            Remove-DirIfExists (Join-Path $themeDir $rel)
        }
    } else { Warn 'aero.msstyles not found' }
    } catch { throw ('msstyles patch failed: ' + $_.Exception.Message) }

    Set-Content -Path (Join-Path $P.Work 'theme-gate.txt') -Value ('msstyles hits=' + $total) -Encoding UTF8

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
