# PICXY-OS 11 :: shared helpers (dot-sourced by every phase)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$global:P = @{}
$P.Root      = Split-Path -Parent $PSScriptRoot
$P.Config    = Join-Path $P.Root 'config'
$P.Oem       = Join-Path $P.Root 'oem'
$P.Work      = Join-Path $P.Root 'work'
$P.Out       = Join-Path $P.Root 'out'
$P.Mount     = Join-Path $P.Work 'mount'
$P.IsoDir    = Join-Path $P.Work 'iso'
$P.Iso       = Join-Path $P.Work 'dl\Win11_22H2_English_x64v2.iso'
$P.Lcu       = Join-Path $P.Work 'dl\kb5030219-x64.msu'
$P.BaseWim   = Join-Path $P.Work 'install_base.wim'
$P.BaseBuild  = '10.0.22621.1702'
$P.TargetBuild = '22621.2283'
$P.ProductName = 'PICXY-OS 11'

$cfgFile = Join-Path $P.Config 'PICXY-Build.json'
if (Test-Path $cfgFile) {
    $cfg = Get-Content $cfgFile -Raw | ConvertFrom-Json
    foreach ($prop in $cfg.PSObject.Properties) {
        $envName = 'PICXY_' + $prop.Name.ToUpper()
        if ([string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable($envName))) {
            [Environment]::SetEnvironmentVariable($envName, [string]$prop.Value)
        }
    }
}

$P.EditionIndex = 6
if ($env:PICXY_EDITION) { $P.EditionIndex = [int]$env:PICXY_EDITION }
$P.KeepStore = ($env:PICXY_KEEP_STORE -eq 'true')
$P.KeepXbox  = ($env:PICXY_KEEP_XBOX -eq 'true')
$P.OutIso    = Join-Path $P.Out ('PICXY-OS11-' + $P.TargetBuild + '-Pro-x64.iso')

function Log  { param([string]$Message) Write-Host ('[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message) }
$global:PICXY_WARNINGS = New-Object System.Collections.ArrayList
function Warn {
    param([string]$Message)
    Log ('WARN >> ' + $Message)
    [void]$global:PICXY_WARNINGS.Add($Message)
    if ($env:GITHUB_ACTIONS) { Write-Host ('::warning::' + $Message) }
}
function Get-WarningCount { if ($global:PICXY_WARNINGS) { return $global:PICXY_WARNINGS.Count } ; return 0 }

function Get-CfgList {
    param([string]$File)
    $path = Join-Path $P.Config $File
    if (-not (Test-Path $path)) { return @() }
    return @(Get-Content $path | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
}

function Test-NameMatch {
    param([string]$Name, [string[]]$Patterns)
    $short = ($Name -split '_')[0]
    foreach ($pat in $Patterns) {
        if ($pat.Contains('*')) {
            if ($Name -like $pat -or $short -like $pat) { return $true }
        } elseif ($short -like ($pat + '*')) { return $true }
    }
    return $false
}

$script:RegTypeMap = @{ 'DWord' = 'REG_DWORD'; 'String' = 'REG_SZ'; 'ExpandString' = 'REG_EXPAND_SZ'; 'QWord' = 'REG_QWORD'; 'Binary' = 'REG_BINARY'; 'MultiString' = 'REG_MULTI_SZ' }

function Convert-ToRegPath {
    param([string]$KeyPath)
    return ($KeyPath -replace '^HKLM:\\', 'HKLM\' -replace '^HKCU:\\', 'HKCU\' -replace '^HKCR:\\', 'HKCR\')
}

function Invoke-RegExe {
    # native reg.exe with EAP safely lowered: stderr never becomes a terminating error
    param([string[]]$RegArgs)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $null = & reg.exe @RegArgs 2>&1 | Out-String
        return $LASTEXITCODE
    } catch { return 1 } finally { $ErrorActionPreference = $prev }
}

function Set-RegValue {
    param([string]$KeyPath, [string]$Name, $Value, [string]$Type = 'DWord')
    $regPath = Convert-ToRegPath $KeyPath
    $regType = $script:RegTypeMap[$Type]
    if (-not $regType) { $regType = 'REG_DWORD' }
    if ($Type -eq 'Binary') {
        $data = (@($Value) | ForEach-Object { ([byte]$_).ToString('x2') }) -join ''
    } else {
        $data = [string]$Value
    }
    $null = Invoke-RegExe (@('add', $regPath, '/v', $Name, '/t', $regType, '/d', $data, '/f'))
}

function Remove-RegValue {
    param([string]$KeyPath, [string]$Name)
    $regPath = Convert-ToRegPath $KeyPath
    $null = Invoke-RegExe (@('delete', $regPath, '/v', $Name, '/f'))
}

function Set-SvcStart {
    param([string]$ServiceName, [int]$StartValue)
    $bases = @('HKLM\PICXY_SYSTEM\ControlSet001\Services', 'HKLM\PICXY_SYSTEM\CurrentControlSet\Services')
    $found = $false
    foreach ($b in $bases) {
        $k = $b + '\' + $ServiceName
        $q = Invoke-RegExe (@('query', $k))
        if ($q -eq 0) {
            $null = Invoke-RegExe (@('add', $k, '/v', 'Start', '/t', 'REG_DWORD', '/d', [string]$StartValue, '/f'))
            $found = $true
        }
    }
    if (-not $found) { Log ('service already absent (ok): ' + $ServiceName) }
}

$HiveMap = [ordered]@{
    'SYSTEM'     = 'HKLM\PICXY_SYSTEM'
    'SOFTWARE'   = 'HKLM\PICXY_SOFTWARE'
    'COMPONENTS' = 'HKLM\PICXY_COMPONENTS'
    'DEFAULT'    = 'HKLM\PICXY_DEFAULT'
}

function Mount-OfflineHives {
    foreach ($h in $HiveMap.Keys) {
        $target = $HiveMap[$h]
        $file = Join-Path $P.Mount ('Windows\System32\config\' + $h)
        $code = Invoke-RegExe (@('load', $target, $file))
        if ($code -ne 0) { Warn ('could not load hive ' + $h) } else { Log ('hive loaded: ' + $h) }
    }
}

function Dismount-OfflineHives {
    [gc]::Collect(); [gc]::WaitForPendingFinalizers(); Start-Sleep -Milliseconds 400
    $list = @($HiveMap.Values)
    [array]::Reverse($list)
    foreach ($target in $list) {
        $ok = $false
        for ($i = 0; $i -lt 15 -and -not $ok; $i++) {
            $code = Invoke-RegExe (@('unload', $target))
            if ($code -eq 0) { $ok = $true }
            else { [gc]::Collect(); [gc]::WaitForPendingFinalizers(); Start-Sleep -Seconds 2 }
        }
        if (-not $ok) { Warn ('could not unload hive ' + $target) } else { Log ('hive unloaded: ' + $target) }
    }
}

function Get-MountedEntry {
    param([string]$ImagePath)
    try { Get-WindowsImage -Mounted | Where-Object { $_.ImagePath -eq $ImagePath } } catch { $null }
}

function Mount-IsoWithLetter {
    # Mount the build ISO and return its drive letter. Letter assignment can lag
    # (or be disabled on server images) -> poll, then assign one explicitly.
    param([string]$IsoPath, [int]$Tries = 15)
    $disk = Mount-DiskImage -ImagePath $IsoPath -PassThru
    $drive = ''
    for ($try = 1; $try -le $Tries -and -not $drive; $try++) {
        Start-Sleep -Seconds 2
        $dn = $null
        try { $dn = ($disk | Get-Disk -ErrorAction Stop).Number } catch { }
        try {
            $v = $disk | Get-Volume -ErrorAction Stop
            if ($v -and $v.DriveLetter) { $drive = [string]$v.DriveLetter }
        } catch { }
        if (-not $drive -and $null -ne $dn) {
            try {
                $p = Get-Partition -DiskNumber $dn -ErrorAction Stop |
                    Where-Object { $_.DriveLetter } | Select-Object -First 1
                if ($p) { $drive = [string]$p.DriveLetter }
            } catch { }
        }
        if (-not $drive -and $null -ne $dn) {
            try {
                $p = Get-Partition -DiskNumber $dn -ErrorAction Stop |
                    Where-Object { $_.Type -notin @('Reserved', 'Unknown') -and -not $_.DriveLetter } |
                    Select-Object -First 1
                if ($p) { $p | Add-PartitionAccessPath -AssignDriveLetter -ErrorAction Stop; Log 'ISO drive letter assigned explicitly' }
            } catch { }
        }
        if (-not $drive) { Log ('waiting for ISO drive letter (try ' + $try + '/' + $Tries + ')') }
    }
    if (-not $drive) { throw 'ISO drive letter not found after polling' }
    Log ('ISO mounted on ' + $drive + ':')
    return $drive
}

function Mount-PhaseImage {
    param([string]$ImagePath)
    $stale = Get-MountedEntry $ImagePath
    foreach ($s in @($stale)) {
        if ($s) { Log ('discarding stale mount ' + $s.MountPath); Dismount-WindowsImage -Path $s.MountPath -Discard }
    }
    if (Test-Path $P.Mount) { Remove-Item -LiteralPath $P.Mount -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Force -Path $P.Mount | Out-Null
    Log ('mounting ' + $ImagePath)
    Mount-WindowsImage -ImagePath $ImagePath -Index 1 -Path $P.Mount | Out-Null
    foreach ($rel in @('Windows\Temp', 'Windows\WinSxS\Temp', 'Windows\WinSxS\Temp\PendingDeletes', 'Windows\WinSxS\Temp\InFlight')) {
        $full = Join-Path $P.Mount $rel
        if (-not (Test-Path $full)) { New-Item -ItemType Directory -Force -Path $full | Out-Null; Log ('recreated after mount: ' + $rel) }
    }
}

function Save-PhaseImage {
    Log 'saving image (long step)'
    Dismount-WindowsImage -Path $P.Mount -Save -CheckIntegrity | Out-Null
    Log 'image saved'
}

# ---- hardened removal: ACL / attributes / long paths / retries --------------
function Invoke-Cmd {
    # run one command line through cmd.exe with EAP lowered: PowerShell 5.1
    # turns redirected native stderr into terminating NativeCommandErrors under
    # $ErrorActionPreference='Stop' (same reason Invoke-RegExe exists), which
    # silently killed takeown/icacls -> the image DACL never changed (build-19:
    # verify showed TrustedInstaller:(F)/Administrators:(RX) after the "grant").
    param([string]$CommandLine)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = (cmd.exe /c ($CommandLine + ' 2>&1')) -join ' '
        return @{ Code = $LASTEXITCODE; Out = (($out -replace '\s+', ' ').Trim()) }
    } catch {
        return @{ Code = -1; Out = (('THROW: ' + $_.Exception.Message) -replace '\s+', ' ').Trim() }
    } finally { $ErrorActionPreference = $prev }
}

$script:PicxyPrivReady = $false
function Enable-ImagePrivileges {
    # SeTakeOwnership/SeBackup/SeRestore let an elevated admin take ownership of
    # TrustedInstaller-owned files inside the mount; compiled once per process.
    if ($script:PicxyPrivReady) { return }
    if (-not ('Picxy.NativePriv' -as [type])) {
        try {
            Add-Type -Namespace Picxy -Name NativePriv -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("advapi32.dll", SetLastError=true)]
public static extern bool OpenProcessToken(System.IntPtr h, uint access, out System.IntPtr token);
[System.Runtime.InteropServices.DllImport("advapi32.dll", SetLastError=true)]
public static extern bool LookupPrivilegeValue(string system, string name, out long luid);
[System.Runtime.InteropServices.DllImport("advapi32.dll", SetLastError=true)]
public static extern bool AdjustTokenPrivileges(System.IntPtr token, bool disAll, ref TOKEN_PRIVILEGES newState, int len, System.IntPtr prev, System.IntPtr retLen);
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern System.IntPtr GetCurrentProcess();
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
public struct TOKEN_PRIVILEGES { public int Count; public long Luid; public int Attr; }
public static bool Enable(string name) {
    System.IntPtr tok;
    if (!OpenProcessToken(GetCurrentProcess(), 0x28, out tok)) return false;
    long luid;
    if (!LookupPrivilegeValue(null, name, out luid)) return false;
    TOKEN_PRIVILEGES tp;
    tp.Count = 1;
    tp.Luid = luid;
    tp.Attr = 0x2;
    return AdjustTokenPrivileges(tok, false, ref tp, 0, System.IntPtr.Zero, System.IntPtr.Zero);
}
'@ -ErrorAction Stop
        } catch { Log ('privilege helper unavailable: ' + $_.Exception.Message) }
    }
    $script:PicxyPrivReady = $true
    foreach ($pv in @('SeTakeOwnershipPrivilege', 'SeBackupPrivilege', 'SeRestorePrivilege')) {
        try { $null = [Picxy.NativePriv]::Enable($pv) } catch { }
    }
}

function Clear-Restrictions {
    # 1) enable takeover privileges, 2) OWNERSHIP first (icacls /grant needs the
    # owner's WRITE_DAC), 3) every native tool through Invoke-Cmd (EAP-safe),
    # 4) VERIFY the (F)/(M) ace is really there. Builds 18/19 proved the old
    # 2>$null calls never changed the DACL: every file delete stayed denied.
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    if (-not (Test-Path -LiteralPath $Path)) { return }
    Enable-ImagePrivileges
    $isDir = Test-Path -LiteralPath $Path -PathType Container
    $pq = '"' + $Path + '"'
    if ($isDir) { $to = Invoke-Cmd ('takeown /F ' + $pq + ' /R /A /D Y') }
    else { $to = Invoke-Cmd ('takeown /F ' + $pq + ' /A /D Y') }
    if ($isDir) { $ic = Invoke-Cmd ('icacls ' + $pq + ' /grant *S-1-5-32-544:(F) /T /C /Q') }
    else { $ic = Invoke-Cmd ('icacls ' + $pq + ' /grant *S-1-5-32-544:(F) /C /Q') }
    if ($isDir) { $at = Invoke-Cmd ('attrib -R -H -S ' + $pq + ' /S /D') }
    else { $at = Invoke-Cmd ('attrib -R -H -S ' + $pq) }
    $ver = Invoke-Cmd ('icacls ' + $pq)
    $granted = ($ver.Out -match '(S-1-5-32-544|Administrators):[^\r\n]*\([FM]\)')
    if (-not $granted) {
        $ev = (('takeown=' + $to.Code + ' [' + $to.Out + '] icacls=' + $ic.Code + ' [' + $ic.Out + '] attr=' + $at.Code) -replace '\s+', ' ').Trim()
        $acl = [string]$ver.Out
        if ($acl.Length -gt 200) { $acl = $acl.Substring(0, 200) }
        Log ('ACL FAIL on ' + $Path + ' :: ' + $ev + ' :: ' + $acl)
    }
}

function Remove-ForceDir {
    param([string]$Path, [int]$Tries = 4)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if (-not (Test-Path -LiteralPath $Path)) { return $true }
    for ($i = 1; $i -le $Tries; $i++) {
        Clear-Restrictions $Path
        $null = Invoke-Cmd ('rd /s /q "' + $Path + '"')
        if (-not (Test-Path -LiteralPath $Path)) { return $true }
        try { Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue } catch { }
        if (-not (Test-Path -LiteralPath $Path)) { return $true }
        try {
            Get-ChildItem -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue |
                ForEach-Object { try { $_.Attributes = 'Normal' } catch { } }
        } catch { }
        # final bullet: .NET with the \\?\ prefix (bypasses MAX_PATH and PS5.1 quirks)
        try {
            $lp = '\\?\' + $Path
            if (Test-Path -LiteralPath $lp) {
                if (Test-Path -LiteralPath $lp -PathType Container) { [System.IO.Directory]::Delete($lp, $true) }
                else { [System.IO.File]::Delete($lp) }
            }
        } catch { }
        if (-not (Test-Path -LiteralPath $Path)) { return $true }
        Start-Sleep -Milliseconds 400
    }
    return (-not (Test-Path -LiteralPath $Path))
}

function Remove-DirIfExists {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        if (Remove-ForceDir -Path $Path) { Log ('deleted dir: ' + (Split-Path $Path -Leaf)) }
        else { Warn ('not fully deleted: ' + $Path) }
    }
}

function Remove-FileIfExists {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        foreach ($attempt in 1..3) {
            Clear-Restrictions $Path
            $null = Invoke-Cmd ('attrib -R -H -S "' + $Path + '"')
            try { [IO.File]::SetAttributes($Path, [IO.FileAttributes]::Normal) } catch { }
            Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
            if (-not (Test-Path -LiteralPath $Path)) { break }
            Start-Sleep -Milliseconds 300
        }
        if (Test-Path -LiteralPath $Path) { Warn ('file not deleted: ' + $Path) }
        else { Log ('deleted file: ' + (Split-Path $Path -Leaf)) }
    }
}

# ---- component payload helpers (Remove-Payloads.txt) ------------------------
function Get-ImagePayloadMatches {
    # resolve a payload pattern against the mounted image; outputs the matching
    # items directly (or nothing when there is no match) - NEVER wrap the result,
    # an empty wrapped array would reach the caller as one bogus element.
    param([string]$Pattern)
    if ([string]::IsNullOrWhiteSpace($Pattern)) { return }
    $Pattern = $Pattern.Trim()
    $wild = $Pattern.IndexOfAny([char[]]'*?')
    if ($wild -lt 0) {
        $full = Join-Path $P.Mount $Pattern
        if (Test-Path -LiteralPath $full) { Get-Item -LiteralPath $full -Force }
        return
    }
    $dirPart = $Pattern.Substring(0, $wild)
    $slash = $dirPart.LastIndexOf('\')
    if ($slash -ge 0) {
        $dirRel = $Pattern.Substring(0, $slash)
        $leaf = $Pattern.Substring($slash + 1)
    } else {
        $dirRel = ''
        $leaf = $Pattern
    }
    $dir = $P.Mount
    if ($dirRel) { $dir = Join-Path $P.Mount $dirRel }
    if (-not (Test-Path -LiteralPath $dir)) { return }
    Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $leaf }
}

function Remove-ImagePayloadItem {
    # hardened delete of one payload item (file or directory)
    # returns @{ Ok = bool; MB = double }; Ok=$false must be turned into a Warn by the caller
    param($Item)
    if ($null -eq $Item -or [string]::IsNullOrWhiteSpace([string]$Item.FullName)) {
        return [pscustomobject]@{ Ok = $false; MB = 0.0 }
    }
    $path = $Item.FullName
    $mb = 0.0
    try {
        if ($Item.PSIsContainer) {
            $sum = (Get-ChildItem -LiteralPath $path -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
            if ($sum) { $mb = [double]$sum / 1MB }
        } else {
            $mb = [double]$Item.Length / 1MB
        }
    } catch { $mb = 0.0 }
    # Remove-ForceDir handles files AND directories: Clear-Restrictions per
    # attempt (takeown/icacls/attrib), rd + Remove-Item, then the \\?\ bullet.
    $ok = Remove-ForceDir -Path $path
    return [pscustomobject]@{ Ok = $ok; MB = $mb }
}

# ---- acceptance gates: nothing may be left silently undone ----------------
$global:PICXY_GATE = @{ Pass = (New-Object System.Collections.ArrayList); Fail = (New-Object System.Collections.ArrayList) }
function Gate-Check {
    param([string]$Name, [bool]$Ok, [string]$Detail = '')
    if ($Ok) {
        [void]$global:PICXY_GATE.Pass.Add($Name)
        Log ('GATE ok   :: ' + $Name)
    } else {
        [void]$global:PICXY_GATE.Fail.Add(($Name + ' :: ' + $Detail).TrimEnd(' :'))
        Log ('GATE FAIL :: ' + $Name + ' :: ' + $Detail)
    }
}
function Gate-Report {
    param([string]$Path = '')
    $failList = @($global:PICXY_GATE.Fail)
    $passCount = $global:PICXY_GATE.Pass.Count
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add('PICXY-OS 11 :: verification report')
    [void]$lines.Add(('passed: ' + $passCount))
    [void]$lines.Add(('failed: ' + $failList.Count))
    if ($failList.Count -gt 0) {
        [void]$lines.Add('')
        [void]$lines.Add('FAILED CHECKS:')
        foreach ($f in $failList) { [void]$lines.Add('  - ' + $f) }
    }
    $warnList = @($global:PICXY_WARNINGS)
    [void]$lines.Add('')
    [void]$lines.Add(('warnings: ' + $warnList.Count))
    foreach ($w in $warnList) { [void]$lines.Add('  ! ' + $w) }
    $text = $lines -join [Environment]::NewLine
    if ($Path) { Set-Content -Path $Path -Value $text -Encoding UTF8 }
    Write-Host $text
    if ($failList.Count -gt 0) {
        throw ('VERIFY FAILED - ' + $failList.Count + ' check(s) not satisfied: ' + ($failList -join ' | '))
    }
}
