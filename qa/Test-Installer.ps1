[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $EvidenceDirectory,
    [string] $PesterManifest,
    [switch] $Coverage
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$started = [DateTime]::UtcNow
if ($PesterManifest) { Import-Module $PesterManifest -Force }
else { Import-Module Pester -RequiredVersion 4.10.1 -Force }
$pester = Get-Module Pester
if ($pester.Version -ne [version]'4.10.1') { throw 'Expected Pester 4.10.1.' }
$null = New-Item -ItemType Directory -Path $EvidenceDirectory -Force
$arguments = @{
    Script = Join-Path $root 'tests/Installation.Tests.ps1'
    PassThru = $true; Quiet = $true
    OutputFile = Join-Path $EvidenceDirectory 'pester.xml'
    OutputFormat = 'NUnitXml'
}
if ($Coverage) {
    $arguments.CodeCoverage = @('install.ps1', 'uninstall.ps1', 'scripts/Aqw.Installation.psm1', 'scripts/Update-InstallManifest.ps1') |
        ForEach-Object { Join-Path $root $_ }
}
$result = Invoke-Pester @arguments
$metric = $null
if ($Coverage) {
    $data = $result.CodeCoverage
    $hit = @($data.HitCommands | ForEach-Object { "$($_.File):$($_.Line)" } | Sort-Object -Unique)
    $miss = @($data.MissedCommands | ForEach-Object { "$($_.File):$($_.Line)" } | Sort-Object -Unique)
    $total = @($hit + $miss | Sort-Object -Unique).Count
    if (!$total) { throw 'No instrumented PowerShell lines were measured.' }
    $metric = [ordered]@{
        lines_hit = $hit.Count; instrumented_lines = $total
        line_percent = [Math]::Round(100 * $hit.Count / $total, 2)
        commands_hit = $data.NumberOfCommandsExecuted; commands_analyzed = $data.NumberOfCommandsAnalyzed
        branch_coverage = 'UNVERIFIED'
    }
}
$end = [DateTime]::UtcNow
$coverageFails = $Coverage -and 100 * $metric.lines_hit -lt 90 * $metric.instrumented_lines
$exitCode = if (!$result.TotalCount -or $result.FailedCount -or $coverageFails) { 1 } else { 0 }
$summary = [ordered]@{
    gate = 'installer'; scope = 'Isolated Windows homes'
    powershell = $PSVersionTable.PSVersion.ToString(); pester = $pester.Version.ToString()
    started_utc = $started.ToString('o'); ended_utc = $end.ToString('o')
    duration_seconds = [Math]::Round(($end - $started).TotalSeconds, 2); exit_code = $exitCode
    total = $result.TotalCount; passed = $result.PassedCount
    failed = $result.FailedCount; skipped = $result.SkippedCount; coverage = $metric
}
$summary | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $EvidenceDirectory 'installer.json') -Encoding UTF8
$summary | ConvertTo-Json -Depth 5
exit $exitCode
