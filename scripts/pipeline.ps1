# PICXY-OS 11 :: run all build phases in order
$ErrorActionPreference = 'Stop'
# The GitHub runner's live Defender holds handles on files inside the mount
# (its own SecurityHealth/smartscreen binaries + cursor scans) and breaks
# deletes -> exclude the workspace before any phase runs.
try {
    Add-MpPreference -ExclusionPath (Split-Path $PSScriptRoot -Parent) -ErrorAction Stop
    Write-Host 'defender exclusion added: workspace'
} catch {
    Write-Host ('defender exclusion skipped: ' + $_.Exception.Message)
}
$phases = @('10-analyze','20-extract','30-update','40-cleanup','45-slim','50-registry','55-theme','58-verify','60-assemble','70-finalize')
$sw = [Diagnostics.Stopwatch]::StartNew()
foreach ($ph in $phases) {
    $file = Join-Path $PSScriptRoot ($ph + '.ps1')
    Write-Host ("`n############ {0} ############" -f $ph)
    try { & $file }
    catch {
        Write-Host ('PICXY-PHASE-FAILED: ' + $ph + ' :: ' + $_.Exception.Message)
        throw
    }
    Write-Host ("### {0} OK  ({1:n1} min elapsed)" -f $ph, $sw.Elapsed.TotalMinutes)
}
Write-Host ("`nALL PHASES COMPLETE in {0:n1} minutes" -f $sw.Elapsed.TotalMinutes)
