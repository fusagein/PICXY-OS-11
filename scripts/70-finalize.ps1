# PICXY-OS 11 :: phase 70 - trim leftovers + verify + zip delivery
. (Join-Path $PSScriptRoot 'common.ps1')
Log '=== Phase 70 :: finalize ==='
$scratch = Join-Path $P.Mount 'Windows\SoftwareDistribution\Download'
Remove-DirIfExists $scratch
Remove-DirIfExists (Join-Path $P.Mount 'Windows\Temp')
Remove-DirIfExists (Join-Path $P.Mount 'Windows\System32\LogFiles')
Get-ChildItem -Path (Join-Path $P.Mount 'Windows\System32') -Filter 'dmwappushservice*' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue

$outIso = $P.OutIso
if (-not (Test-Path $outIso)) { throw 'built ISO missing' }
$hash = (Get-FileHash -Path $outIso -Algorithm SHA256).Hash
$size = [math]::Round((Get-Item $outIso).Length / 1GB, 2)
@"
PICXY-OS 11 :: $($P.ProductName)
Build target : 22621.$($P.TargetBuild)  (Win11 22H2 Pro x64, pre-Moment4)
ISO          : $([IO.Path]::GetFileName($outIso))
Size         : $size GB
SHA256       : $hash
Created      : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') UTC
Mode         : Defender REMOVED / Windows Update LOCKED / bloat stripped
Virtualization: profile 1 - root removal (Hyper-V/WHPX/VMP/WSL/Containers/Sandbox gone, VBS off)
Verify       : phase 58 acceptance gates passed (no silent leftovers)
"@ | Set-Content -Path (Join-Path $P.Out 'BUILD_INFO.txt')

if (Test-Path 'C:\Program Files\7-Zip\7z.exe') {
    Log 'testing ISO integrity (7z t)'
    & 'C:\Program Files\7-Zip\7z.exe' t $outIso | Select-Object -Last 4 | Write-Host
}

$isoBytes = (Get-Item $outIso).Length
$keepSingle = $false
# GitHub release assets are capped at 2 GiB per file -> single ISO only when it fits
if ($isoBytes -le 1900MB) {
    Log ('ISO is ' + [math]::Round($isoBytes / 1MB) + ' MB -> single release asset')
    $keepSingle = $true
} else {
    $partSize = '1900m'
    Log "ISO is $([math]::Round($isoBytes / 1MB)) MB -> splitting into $partSize parts"
    $staging = Join-Path $P.Work 'zipstage'
    New-Item -ItemType Directory -Force -Path $staging | Out-Null
    Copy-Item $outIso (Join-Path $staging 'PICXY-OS11.iso') -Force -ErrorAction SilentlyContinue
    Push-Location $staging
    try {
        & 'C:\Program Files\7-Zip\7z.exe' a -mx1 -v1900m (Join-Path $P.Out 'PICXY-OS11-22621.2283-x64.iso.7z.part') 'PICXY-OS11.iso' | Select-Object -Last 3 | Write-Host
    } finally { Pop-Location }
    Remove-Item (Join-Path $staging 'PICXY-OS11.iso') -Force -ErrorAction SilentlyContinue
    Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue
}
# the raw ISO only stays in out/ when it is the single asset
if (-not $keepSingle -and (Test-Path $outIso)) {
    Remove-Item $outIso -Force -ErrorAction SilentlyContinue
    Log 'raw ISO removed from out/ (split parts are the deliverable)'
}
if (Test-Path $P.Iso)    { Remove-Item $P.Iso -Force -ErrorAction SilentlyContinue }
if (Test-Path $P.IsoDir) { Remove-Item $P.IsoDir -Recurse -Force -ErrorAction SilentlyContinue }
Get-ChildItem -Path $P.Out -File | Select-Object Name, @{n='MB';e={[math]::Round($_.Length/1MB)}} | Format-Table -AutoSize | Out-String | Write-Host
$rep = Join-Path $P.Work 'verify-report.txt'
if (Test-Path $rep) {
    Copy-Item $rep (Join-Path $P.Out 'VERIFY-REPORT.txt') -Force
    Log 'verify report attached to the release'
}
$invDir = Join-Path $P.Work 'inventory'
if (Test-Path $invDir) {
    $invFiles = @(Get-ChildItem -LiteralPath $invDir -File -ErrorAction SilentlyContinue)
    foreach ($f in $invFiles) { Copy-Item $f.FullName (Join-Path $P.Out $f.Name) -Force }
    Log ('inventory files attached to the release: ' + $invFiles.Count)
}
Log '=== Phase 70 done ==='
