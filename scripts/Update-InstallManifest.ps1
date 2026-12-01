[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Aqw.Installation.psm1') -ErrorAction Stop
Update-AqwManifest -PackageRoot (Split-Path -Parent $PSScriptRoot) -WhatIf:$WhatIfPreference
