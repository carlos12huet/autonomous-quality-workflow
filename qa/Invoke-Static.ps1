[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $AnalyzerManifest,
    [Parameter(Mandatory)] [string] $EvidenceDirectory
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$started = [DateTime]::UtcNow
Import-Module $AnalyzerManifest -Force
$analyzer = Get-Module PSScriptAnalyzer
if ($analyzer.Version -ne [version]'1.24.0') { throw 'Expected PSScriptAnalyzer 1.24.0.' }
$files = @(
    Get-ChildItem -LiteralPath $root -File -Filter '*.ps1'
    foreach ($folder in 'qa', 'scripts', 'tests') {
        Get-ChildItem -LiteralPath (Join-Path $root $folder) -Recurse -File -Include '*.ps1','*.psm1'
    }
)
$severity = @('Error', 'Warning')
$rules = @(Get-ScriptAnalyzerRule -Severity $severity | Select-Object -ExpandProperty RuleName | Sort-Object)
$exceptions = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'analyzer-exceptions.json') -Raw | ConvertFrom-Json
$findings = @(
    foreach ($file in $files) {
        foreach ($issue in (Invoke-ScriptAnalyzer -Path $file.FullName -Severity $severity)) {
            $allowed = @($exceptions | Where-Object {
                $_.file -ceq $issue.ScriptName -and $_.rule -ceq $issue.RuleName -and
                $issue.Severity.ToString() -eq 'Warning' -and $issue.Message.Contains("'$($_.symbol)'")
            })
            $reason = if ($allowed.Count -eq 1) { $allowed[0].reason }
            [pscustomobject]@{
                rule = $issue.RuleName; severity = $issue.Severity.ToString()
                file = $issue.ScriptName; line = $issue.Line
                message = $issue.Message; exception = $reason
            }
        }
    }
)
$unaccepted = @($findings | Where-Object { !$_.exception }).Count
$end = [DateTime]::UtcNow
$report = [ordered]@{
    gate = 'powershell-static'; version = $analyzer.Version.ToString()
    started_utc = $started.ToString('o'); ended_utc = $end.ToString('o')
    duration_seconds = [Math]::Round(($end - $started).TotalSeconds, 2)
    severities = $severity; rules_available = $rules; files = $files.Count
    findings = $findings; unaccepted = $unaccepted; exit_code = [int]($unaccepted -gt 0)
}
$null = New-Item -ItemType Directory -Path $EvidenceDirectory -Force
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $EvidenceDirectory 'analyzer.json') -Encoding UTF8
Write-Output "PSScriptAnalyzer $($analyzer.Version): $($files.Count) files, $($findings.Count) findings, $unaccepted unaccepted."
if ($unaccepted) { $findings | Where-Object { !$_.exception } | Format-Table rule,severity,file,line; exit 1 }
