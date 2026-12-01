[CmdletBinding(SupportsShouldProcess)]
param(
    [string] $CodexHome,
    [switch] $Update
)

$ErrorActionPreference = 'Stop'
try {
    Import-Module (Join-Path $PSScriptRoot 'scripts/Aqw.Installation.psm1') -ErrorAction Stop
    Invoke-AqwInstallation -PackageRoot $PSScriptRoot -CodexHome $CodexHome -Update:$Update -Authorize {
        param($target, $action)
        $PSCmdlet.ShouldProcess($target, $action)
    }
} catch {
    Write-Error -ErrorRecord $_ -ErrorAction Continue
    exit 1
}
