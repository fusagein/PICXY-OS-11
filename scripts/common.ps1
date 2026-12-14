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
function Warn { param([string]$Message) Log ('WARN >> ' + $Message) }

function Get-CfgList {
    param([string]$File)
    $path = Join-Path $P.Config $File
    if (-not (Test-Path $path)) { return @() }
    return @(Get-Content $path | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
}

function Test-NameMatch {
    param([string]$Name, [string[]]$Patterns)
    $short = ($Name -split '_')[0]
    foreach ($p in $Patterns) {
        if ($p.Contains('*')) {
            if ($Name -like $p -or $short -like $p) { return $true }
        } elseif ($short -like ($p + '*')) { return $true }
    }
    return $false
}

function New-RegKey {
    param([string]$KeyPath)
    if (-not (Test-Path -LiteralPath $KeyPath)) { $null = New-Item -Path $KeyPath -Force }
}

function Set-RegValue {
    param([string]$KeyPath, [string]$Name, $Value, [string]$Type = 'DWord')
    New-RegKey $KeyPath
    $null = New-ItemProperty -LiteralPath $KeyPath -Name $Name -Value $Value -PropertyType $Type -Force
}

function Remove-RegValue {
    param([string]$KeyPath, [string]$Name)
    if (Test-Path -LiteralPath $KeyPath) { Remove-ItemProperty -LiteralPath $KeyPath -Name $Name -ErrorAction SilentlyContinue }
}

function Set-SvcStart {
    param([string]$ServiceName, [int]$StartValue)
    $bases = @('HKLM:\PICXY_SYSTEM\ControlSet001\Services', 'HKLM:\PICXY_SYSTEM\CurrentControlSet\Services')
    $found = $false
    foreach ($b in $bases) {
        $k = Join-Path $b $ServiceName
        if (Test-Path -LiteralPath $k) {
            $null = New-ItemProperty -LiteralPath $k -Name 'Start' -Value $StartValue -PropertyType DWord -Force
            $found = $true
        }
    }
    if (-not $found) { Warn ('service not found: ' + $ServiceName) }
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
        $null = & reg.exe load $target $file 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { Warn ('could not load hive ' + $h) } else { Log ('hive loaded: ' + $h) }
    }
}

function Dismount-OfflineHives {
    $list = @($HiveMap.Values)
    [array]::Reverse($list)
    foreach ($target in $list) {
        $ok = $false
        for ($i = 0; $i -lt 10 -and -not $ok; $i++) {
            $null = & reg.exe unload $target 2>&1 | Out-String
            if ($LASTEXITCODE -eq 0) { $ok = $true } else { Start-Sleep -Seconds 3 }
        }
        if (-not $ok) { Warn ('could not unload hive ' + $target) } else { Log ('hive unloaded: ' + $target) }
    }
}

function Get-MountedEntry {
    param([string]$ImagePath)
    try { Get-WindowsImage -Mounted | Where-Object { $_.ImagePath -eq $ImagePath } } catch { $null }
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
}

function Save-PhaseImage {
    Log 'saving image (long step)'
    Dismount-WindowsImage -Path $P.Mount -Save -CheckIntegrity | Out-Null
    Log 'image saved'
}

function Remove-DirIfExists {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $Path) { Warn ('not fully deleted: ' + $Path) } else { Log ('deleted dir: ' + (Split-Path $Path -Leaf)) }
    }
}

function Remove-FileIfExists {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        Log ('deleted file: ' + (Split-Path $Path -Leaf))
    }
}
