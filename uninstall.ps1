[CmdletBinding(SupportsShouldProcess)]
param([string] $CodexHome)

$ErrorActionPreference = 'Stop'
try {
    Import-Module (Join-Path $PSScriptRoot 'scripts/Aqw.Installation.psm1') -ErrorAction Stop
    Invoke-AqwInstallation -PackageRoot $PSScriptRoot -CodexHome $CodexHome -Uninstall -Authorize {
        param($target, $action)
        $PSCmdlet.ShouldProcess($target, $action)
    }
} catch {
    Write-Error -ErrorRecord $_ -ErrorAction Continue
    exit 1
}
