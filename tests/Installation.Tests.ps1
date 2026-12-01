Set-StrictMode -Version Latest

$packageRoot = Split-Path -Parent $PSScriptRoot
$textEncoding = [Text.UTF8Encoding]::new($false)
$manifest = [IO.File]::ReadAllText((Join-Path $packageRoot 'install-manifest.json')) | ConvertFrom-Json

function Write-Fixture {
    param([string] $Path, [string] $Body)
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    [IO.File]::WriteAllText($Path, $Body, $textEncoding)
}

function Get-FixtureSnapshot {
    param([string] $Root)
    if (![IO.Directory]::Exists($Root)) { return '<missing>' }
    $rows = foreach ($file in (Get-ChildItem -LiteralPath $Root -Recurse -Force -File | Sort-Object FullName)) {
        $file.FullName.Substring($Root.Length) + ':' + (Get-FileHash -LiteralPath $file.FullName).Hash
    }
    return ($rows -join [char]10)
}

function Invoke-FixtureOperation {
    param([string] $Name = 'install', [hashtable] $Arguments = @{}, [string] $Package = $packageRoot)
    $global:LASTEXITCODE = 0
    $output = @(& (Join-Path $Package "$Name.ps1") @Arguments *>&1)
    [pscustomobject]@{ Code = $LASTEXITCODE; Output = ($output -join [char]10) }
}

function New-FixturePackage {
    param([string] $Root)
    $target = Join-Path $Root 'distribution copy'
    foreach ($relative in @('install.ps1','uninstall.ps1','install-manifest.json','VERSION',
        'scripts/Update-InstallManifest.ps1','scripts/Aqw.Installation.psm1') + @($manifest.files.source)) {
        $destination = Join-Path $target $relative
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
        [IO.File]::Copy((Join-Path $packageRoot $relative), $destination)
    }
    return $target
}

function Set-FixtureManifest {
    param([string] $Package, [scriptblock] $Edit)
    $file = Join-Path $Package 'install-manifest.json'
    $definition = [IO.File]::ReadAllText($file) | ConvertFrom-Json
    & $Edit $definition
    Write-Fixture $file ($definition | ConvertTo-Json -Depth 10)
}

function New-FixtureUpdate {
    param([string] $Root)
    $updated = New-FixturePackage $Root
    Set-FixtureManifest $updated { param($m) $m.version = '0.1.1' }
    Write-Fixture (Join-Path $updated 'VERSION') '0.1.1'
    foreach ($relative in @('quality/README.md','instructions/AGENTS.aqw.md')) {
        [IO.File]::AppendAllText((Join-Path $updated $relative), [Environment]::NewLine + 'Update fixture')
    }
    & (Join-Path $updated 'scripts/Update-InstallManifest.ps1')
    return $updated
}

# Probe one file symlink per test session without changing Windows privileges.
$symlinkProbe = [IO.Path]::Combine([IO.Path]::GetTempPath(), ('aqw-symlink-' + [guid]::NewGuid().ToString('N')))
$null = [IO.Directory]::CreateDirectory($symlinkProbe)
$probeTarget = Join-Path $symlinkProbe 'target.txt'
$probeLink = Join-Path $symlinkProbe 'link.txt'
$fileSymlinkSupported = $false
try {
    [IO.File]::WriteAllText($probeTarget, 'fixture')
    $null = New-Item -ItemType SymbolicLink -Path $probeLink -Target $probeTarget -ErrorAction Stop
    $fileSymlinkSupported = $true
} catch {
    Write-Warning 'File symlink test omitted. This session cannot create a Windows file symlink.'
} finally {
    [IO.File]::Delete($probeLink)
    [IO.File]::Delete($probeTarget)
    [IO.Directory]::Delete($symlinkProbe, $false)
}

Describe 'AQW installation and ownership in isolated Windows homes' {
    BeforeEach {
        $sandbox = Join-Path ([IO.Path]::GetTempPath()) ('AQW tests ' + [guid]::NewGuid().ToString('N'))
        $null = [IO.Directory]::CreateDirectory($sandbox)
        $homePath = Join-Path $sandbox 'Codex home with spaces'
        $savedCodexHome = $env:CODEX_HOME
        $savedProfile = $env:USERPROFILE
        $env:CODEX_HOME = $homePath
        $junction = $null
    }

    AfterEach {
        $env:CODEX_HOME = $savedCodexHome
        $env:USERPROFILE = $savedProfile
        if ($junction -and (Get-Item -LiteralPath $junction -ErrorAction SilentlyContinue)) {
            [IO.Directory]::Delete($junction, $false)
        }
        $prefix = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\AQW tests '
        $resolved = (Resolve-Path -LiteralPath $sandbox).ProviderPath
        if (!$resolved.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or
            ((Get-Item -LiteralPath $resolved).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Refusing test cleanup outside the generated directory.'
        }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }

    It 'installs and verifies all 19 destinations using CODEX_HOME with spaces' {
        (Invoke-FixtureOperation).Code | Should Be 0
        $state = Get-Content -LiteralPath (Join-Path $homePath '.aqw/state.json') -Raw | ConvertFrom-Json
        $state.version | Should Be $manifest.version
        @($state.files).Count | Should Be 19
        foreach ($entry in $manifest.files | Where-Object action -eq 'copy') {
            (Get-FileHash -LiteralPath (Join-Path $homePath $entry.destination)).Hash | Should Be $entry.sha256
        }
        $instructions = Get-Content -LiteralPath (Join-Path $homePath 'AGENTS.md') -Raw
        $instructions | Should Match 'BEGIN AQW MANAGED INSTRUCTIONS'
        $instructions | Should Match '<Codex home>/quality/README\.md'
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
        (Test-Path -LiteralPath (Join-Path $homePath 'AGENTS.md')) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
    }

    It 'does not create storage for a dry run and does not write on repetition' {
        $dry = Invoke-FixtureOperation install @{ WhatIf = $true }
        $dry.Code | Should Be 0
        $dry.Output | Should Match 'CREATE AGENTS\.md'
        (Test-Path -LiteralPath $homePath) | Should Be $false
        (Invoke-FixtureOperation).Code | Should Be 0
        $before = Get-FixtureSnapshot $homePath
        (Invoke-FixtureOperation).Output | Should Match 'already in the requested state'
        (Get-FixtureSnapshot $homePath) | Should Be $before
        $dryUninstall = Invoke-FixtureOperation uninstall @{ WhatIf = $true }
        $dryUninstall.Code | Should Be 0
        $dryUninstall.Output | Should Match 'REMOVE AGENTS\.md'
        (Get-FixtureSnapshot $homePath) | Should Be $before
    }

    It 'honors explicit home over CODEX_HOME and resolves the default in a fake profile' {
        $explicit = Join-Path $sandbox 'chosen home'
        (Invoke-FixtureOperation install @{ CodexHome = $explicit }).Code | Should Be 0
        (Test-Path -LiteralPath $homePath) | Should Be $false
        $env:CODEX_HOME = $null
        $env:USERPROFILE = $sandbox
        (Invoke-FixtureOperation).Code | Should Be 0
        (Test-Path -LiteralPath (Join-Path $sandbox '.codex/.aqw/state.json')) | Should Be $true
    }

    It 'round-trips existing UTF-8, UTF-8 BOM, UTF-16 LE and UTF-16 BE instructions byte for byte' {
        $encodings = @($textEncoding, [Text.UTF8Encoding]::new($true), [Text.UnicodeEncoding]::new($false, $true),
            [Text.UnicodeEncoding]::new($true, $true))
        $index = 0
        foreach ($encoding in $encodings) {
            $target = Join-Path $sandbox "encoded $index"
            $null = [IO.Directory]::CreateDirectory($target)
            $agents = Join-Path $target 'AGENTS.md'
            $original = "# Local instructions" + [char]13 + [char]10 + 'Unicode ' + [char]0x00F1 + [char]10 + 'No final newline'
            [IO.File]::WriteAllText($agents, $original, $encoding)
            $before = (Get-FileHash -LiteralPath $agents).Hash
            (Invoke-FixtureOperation install @{ CodexHome = $target }).Code | Should Be 0
            [IO.File]::ReadAllText($agents, $encoding).EndsWith($original) | Should Be $true
            (Invoke-FixtureOperation uninstall @{ CodexHome = $target }).Code | Should Be 0
            (Get-FileHash -LiteralPath $agents).Hash | Should Be $before
            $index++
        }
    }

    It 'preserves an empty preexisting AGENTS file and external edits outside its managed block' {
        $agents = Join-Path $homePath 'AGENTS.md'
        Write-Fixture $agents ''
        (Invoke-FixtureOperation).Code | Should Be 0
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
        [IO.File]::ReadAllText($agents) | Should Be ''
        (Invoke-FixtureOperation).Code | Should Be 0
        $outside = 'An external instruction without a final newline.'
        [IO.File]::AppendAllText($agents, $outside)
        (Invoke-FixtureOperation).Code | Should Be 0
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
        [IO.File]::ReadAllText($agents) | Should Be $outside
    }

    It 'rejects unmanaged copies even when identical and reports all conflicts in dry run' {
        $copy = Join-Path $homePath 'quality/README.md'
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($copy))
        [IO.File]::Copy((Join-Path $packageRoot 'quality/README.md'), $copy)
        Write-Fixture (Join-Path $homePath 'AGENTS.md') ("## " + $manifest.files[-1].legacy_section_heading + [char]10)
        $snapshot = Get-FixtureSnapshot $homePath
        $result = Invoke-FixtureOperation install @{ WhatIf = $true }
        $result.Code | Should Be 1
        $result.Output | Should Match 'quality/README\.md: Existing file is not owned'
        $result.Output | Should Match 'Unmanaged AQW instructions'
        (Invoke-FixtureOperation).Code | Should Be 1
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
        (Get-FixtureSnapshot $homePath) | Should Be $snapshot
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw')) | Should Be $false
    }

    It 'rejects orphaned and malformed delimiters without registering ownership' {
        $agents = Join-Path $homePath 'AGENTS.md'
        $begin = '<!-- BEGIN AQW MANAGED INSTRUCTIONS -->'
        Write-Fixture $agents $begin
        (Invoke-FixtureOperation).Output | Should Match 'ambiguous or malformed'
        Write-Fixture $agents ($begin + [char]10 + '<!-- END AQW MANAGED INSTRUCTIONS -->')
        (Invoke-FixtureOperation).Output | Should Match 'no matching ownership record'
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw')) | Should Be $false
    }

    It 'updates managed files with backups and preserves unrelated configuration and evidence' {
        foreach ($path in @('config.toml','skills/other/SKILL.md','quality-projects/sample/reports/evidence.txt','projects/demo.txt')) {
            Write-Fixture (Join-Path $homePath $path) $path
        }
        Write-Fixture (Join-Path $homePath 'AGENTS.md') 'External instructions'
        (Invoke-FixtureOperation).Code | Should Be 0
        $updated = New-FixtureUpdate $sandbox
        $before = Get-FixtureSnapshot $homePath
        $withoutUpdate = Invoke-FixtureOperation -Package $updated
        $withoutUpdate.Code | Should Be 1
        $withoutUpdate.Output | Should Match 'Use -Update'
        (Invoke-FixtureOperation install @{ Update = $true; WhatIf = $true } $updated).Code | Should Be 0
        (Get-FixtureSnapshot $homePath) | Should Be $before
        (Invoke-FixtureOperation install @{ Update = $true } $updated).Code | Should Be 0
        (Invoke-FixtureOperation -Package $updated).Output | Should Match 'already in the requested state'
        $agents = Get-Content -LiteralPath (Join-Path $homePath 'AGENTS.md') -Raw
        [regex]::Matches($agents, 'BEGIN AQW MANAGED INSTRUCTIONS').Count | Should Be 1
        $agents | Should Match 'Update fixture'
        $agents.EndsWith('External instructions') | Should Be $true
        $transaction = Get-Content -LiteralPath (Join-Path $homePath '.aqw/transaction.json') -Raw | ConvertFrom-Json
        $transaction.status | Should Be 'committed'
        foreach ($file in $transaction.files) {
            (Get-FileHash -LiteralPath (Join-Path $homePath ($transaction.backup + '/' + $file.backupFile))).Hash | Should Be $file.before
        }
        (Invoke-FixtureOperation).Output | Should Match 'downgrades are unsupported'
        (Invoke-FixtureOperation uninstall -Package $updated).Code | Should Be 0
        foreach ($path in @('config.toml','skills/other/SKILL.md','quality-projects/sample/reports/evidence.txt','projects/demo.txt')) {
            [IO.File]::ReadAllText((Join-Path $homePath $path)) | Should Be $path
        }
    }

    It 'preserves user-modified managed copies and the edited AGENTS block during uninstall' {
        (Invoke-FixtureOperation).Code | Should Be 0
        $copy = Join-Path $homePath 'quality/README.md'
        $agents = Join-Path $homePath 'AGENTS.md'
        [IO.File]::AppendAllText($copy, 'Local changes')
        $edited = [IO.File]::ReadAllText($agents).Replace('BEGIN AQW MANAGED INSTRUCTIONS -->', "BEGIN AQW MANAGED INSTRUCTIONS -->" + [char]10 + 'Local changes')
        [IO.File]::WriteAllText($agents, $edited)
        $before = Get-FixtureSnapshot $homePath
        (Invoke-FixtureOperation install @{ Update = $true }).Code | Should Be 1
        (Get-FixtureSnapshot $homePath) | Should Be $before
        $result = Invoke-FixtureOperation uninstall
        $result.Code | Should Be 1
        $result.Output | Should Match 'AQW uninstall is partial'
        [IO.File]::ReadAllText($copy) | Should Match 'Local changes'
        [IO.File]::ReadAllText($agents) | Should Be $edited
        (Test-Path -LiteralPath (Join-Path $homePath 'quality/policies/base-quality-policy.md')) | Should Be $false
        $state = Get-Content -LiteralPath (Join-Path $homePath '.aqw/state.json') -Raw | ConvertFrom-Json
        @($state.files).Count | Should Be 2
        (Invoke-FixtureOperation uninstall).Code | Should Be 1
    }

    It 'rolls back an update after a real file-sharing failure and keeps recovery evidence' {
        (Invoke-FixtureOperation).Code | Should Be 0
        $updated = New-FixtureUpdate $sandbox
        $copy = Join-Path $homePath 'quality/README.md'
        $state = Join-Path $homePath '.aqw/state.json'
        $beforeCopy = (Get-FileHash -LiteralPath $copy).Hash
        $beforeState = (Get-FileHash -LiteralPath $state).Hash
        $agents = Join-Path $homePath 'AGENTS.md'
        $beforeAgents = (Get-FileHash -LiteralPath $agents).Hash
        $lock = [IO.File]::Open($agents, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
        try { $failed = Invoke-FixtureOperation install @{ Update = $true } $updated }
        finally { $lock.Dispose() }
        $failed.Code | Should Be 1
        $failed.Output | Should Match 'transaction rolled-back'
        (Get-FileHash -LiteralPath $copy).Hash | Should Be $beforeCopy
        (Get-FileHash -LiteralPath $state).Hash | Should Be $beforeState
        (Get-FileHash -LiteralPath $agents).Hash | Should Be $beforeAgents
        $journal = Get-Content -LiteralPath (Join-Path $homePath '.aqw/transaction.json') -Raw | ConvertFrom-Json
        $journal.status | Should Be 'rolled-back'
        (Test-Path -LiteralPath (Join-Path $homePath ($journal.backup + '/transaction.json'))) | Should Be $true
        (Invoke-FixtureOperation install @{ Update = $true } $updated).Code | Should Be 0
    }

    It 'removes newly created files during rollback of a first installation' {
        $agents = Join-Path $homePath 'AGENTS.md'
        Write-Fixture $agents 'Original'
        $lock = [IO.File]::Open($agents, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
        try { $failed = Invoke-FixtureOperation }
        finally { $lock.Dispose() }
        $failed.Output | Should Match 'transaction rolled-back'
        $failed.Code | Should Be 1
        [IO.File]::ReadAllText($agents) | Should Be 'Original'
        (Test-Path -LiteralPath (Join-Path $homePath 'quality')) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $homePath 'skills')) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
    }

    It 'preserves a read-only AGENTS file when Windows refuses replacement' {
        $agents = Join-Path $homePath 'AGENTS.md'
        Write-Fixture $agents 'Read-only external instructions'
        $attributes = [IO.File]::GetAttributes($agents)
        [IO.File]::SetAttributes($agents, ($attributes -bor [IO.FileAttributes]::ReadOnly))
        try {
            $result = Invoke-FixtureOperation
            $result.Code | Should Be 1
            $result.Output | Should Match 'transaction rolled-back'
            [IO.File]::ReadAllText($agents) | Should Be 'Read-only external instructions'
            (Test-Path -LiteralPath (Join-Path $homePath 'quality/README.md')) | Should Be $false
            (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
        } finally { [IO.File]::SetAttributes($agents, $attributes) }
    }

    It 'reports partial rollback and preserves bytes changed by another writer' {
        Write-Fixture (Join-Path $homePath 'AGENTS.md') 'Original'
        $package = New-FixturePackage $sandbox
        $module = Import-Module (Join-Path $package 'scripts/Aqw.Installation.psm1') -PassThru -Force
        try {
            & $module {
                function script:Assert-AqwChange {
                    param($Root, $Change)
                    if ($Change.Relative -eq 'quality/README.md') {
                        [IO.File]::WriteAllText([IO.Path]::Combine($Root, 'quality\README.md'), 'External writer')
                        throw 'Injected verification failure'
                    }
                }
            }
            $failure = try {
                Invoke-AqwInstallation -PackageRoot $package -CodexHome $homePath -Authorize { $true }
                'unexpected success'
            } catch { $_.Exception.Message }
            $failure | Should Match 'transaction rollback-partial'
        } finally { Remove-Module -ModuleInfo $module }
        [IO.File]::ReadAllText((Join-Path $homePath 'quality/README.md')) | Should Be 'External writer'
        [IO.File]::ReadAllText((Join-Path $homePath 'AGENTS.md')) | Should Be 'Original'
        (Test-Path -LiteralPath (Join-Path $homePath 'skills/quality-bootstrap/SKILL.md')) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
        $journal = Get-Content -LiteralPath (Join-Path $homePath '.aqw/transaction.json') -Raw | ConvertFrom-Json
        $journal.rollbackErrors[0] | Should Match 'Concurrent file change'
        (Invoke-FixtureOperation).Output | Should Match 'unfinished AQW transaction'
    }

    It 'leaves unsupported AGENTS encoding untouched' {
        $agents = Join-Path $homePath 'AGENTS.md'
        $null = [IO.Directory]::CreateDirectory($homePath)
        [IO.File]::WriteAllBytes($agents, [byte[]]@(0xFF, 0xFE, 0, 0, 0x42, 0, 0, 0))
        $before = Get-FixtureSnapshot $homePath
        (Invoke-FixtureOperation).Output | Should Match 'UTF-32 AGENTS\.md is unsupported'
        (Get-FixtureSnapshot $homePath) | Should Be $before
    }

    It 'rejects changed and missing payload before creating destination directories' {
        $package = New-FixturePackage $sandbox
        $file = Join-Path $package 'quality/README.md'
        [IO.File]::AppendAllText($file, 'tampered')
        (Invoke-FixtureOperation -Package $package).Output | Should Match 'Payload SHA-256 mismatch'
        [IO.File]::Delete($file)
        (Invoke-FixtureOperation -Package $package).Output | Should Match 'Missing payload'
        (Test-Path -LiteralPath $homePath) | Should Be $false
    }

    It 'rejects malformed package identity, version, checksums and AGENTS instructions' {
        $package = New-FixturePackage $sandbox
        $meta = Join-Path $package 'install-manifest.json'
        $original = [IO.File]::ReadAllText($meta)
        foreach ($edit in @(
            { param($m) $m.project = 'unknown' }
            { param($m) $m.version = '1.a.0' }
            { param($m) $m.destination_root = 'elsewhere' }
            { param($m) $m.files[0].sha256 = 'not-a-hash' }
            { param($m) $m.files[0].sha256 = @($m.files[0].sha256) }
            { param($m) $m.files = @($m.files | Select-Object -First 18) }
        )) {
            Write-Fixture $meta $original
            Set-FixtureManifest $package $edit
            (Invoke-FixtureOperation -Package $package).Code | Should Be 1
        }
        Write-Fixture $meta $original
        Write-Fixture (Join-Path $package 'instructions/AGENTS.aqw.md') '# Different heading'
        & (Join-Path $package 'scripts/Update-InstallManifest.ps1')
        (Invoke-FixtureOperation -Package $package).Output | Should Match 'invalid heading or delimiter'
        (Test-Path -LiteralPath $homePath) | Should Be $false
    }

    It 'rejects relative roots, package overlap, missing parents and unknown update ownership' {
        $package = New-FixturePackage $sandbox
        $relative = Invoke-FixtureOperation install @{ CodexHome = 'relative-home' }
        $relative.Output | Should Match 'drive-absolute'
        $traversal = Invoke-FixtureOperation install @{ CodexHome = "$sandbox\..\other" }
        $traversal.Output | Should Match 'Parent traversal'
        (Invoke-FixtureOperation install @{ CodexHome = $package } $package).Output | Should Match 'separate from the distribution'
        $noParent = Invoke-FixtureOperation install @{ CodexHome = (Join-Path $sandbox 'missing parent/child') }
        $noParent.Output | Should Match 'parent directory'
        (Invoke-FixtureOperation install @{ Update = $true }).Output | Should Match 'No managed AQW installation'
        (Test-Path -LiteralPath $homePath) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $sandbox 'missing parent')) | Should Be $false
    }

    It 'stops if the plan changes after authorization' {
        $package = New-FixturePackage $sandbox
        $module = Import-Module (Join-Path $package 'scripts/Aqw.Installation.psm1') -PassThru -Force
        try {
            $failure = try {
                Invoke-AqwInstallation -PackageRoot $package -CodexHome $homePath -Authorize {
                    param($target)
                    Write-Fixture (Join-Path $target 'quality/README.md') 'Concurrent file'
                    $true
                }
                'unexpected success'
            } catch { $_.Exception.Message }
            $failure | Should Match 'destination changed after planning'
        } finally { Remove-Module -ModuleInfo $module }
        [IO.File]::ReadAllText((Join-Path $homePath 'quality/README.md')) | Should Be 'Concurrent file'
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $homePath 'AGENTS.md')) | Should Be $false
    }

    It 'writes failure evidence when backup storage is blocked and changes no payload' {
        $agents = Join-Path $homePath 'AGENTS.md'
        Write-Fixture $agents 'Original instructions'
        Write-Fixture (Join-Path $homePath '.aqw/backups') 'Existing sentinel'
        $failed = Invoke-FixtureOperation
        $failed.Code | Should Be 1
        $failed.Output | Should Match 'Archive unavailable'
        $journal = Get-Content -LiteralPath (Join-Path $homePath '.aqw/transaction.json') -Raw | ConvertFrom-Json
        $journal.status | Should Be 'rolled-back'
        [IO.File]::ReadAllText($agents) | Should Be 'Original instructions'
        [IO.File]::ReadAllText((Join-Path $homePath '.aqw/backups')) | Should Be 'Existing sentinel'
        (Test-Path -LiteralPath (Join-Path $homePath 'quality')) | Should Be $false
    }

    It 'checks missing managed files and safely clears their records during uninstall' {
        (Invoke-FixtureOperation).Code | Should Be 0
        [IO.File]::Delete((Join-Path $homePath 'quality/README.md'))
        [IO.File]::Delete((Join-Path $homePath 'AGENTS.md'))
        (Invoke-FixtureOperation install @{ Update = $true }).Output | Should Match 'missing or locally modified'
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
    }

    It 'rejects traversal, rooted paths, case collisions and unknown manifest actions' {
        $package = New-FixturePackage $sandbox
        $sourceManifest = [IO.File]::ReadAllText((Join-Path $package 'install-manifest.json'))
        $edits = @(
            { param($m) $m.files[0].destination = '../outside.txt' }
            { param($m) $m.files[0].destination = 'C:\outside.txt' }
            { param($m) $m.files[1].destination = 'QUALITY/README.MD' }
            { param($m) $m.files[0].action = 'run' }
        )
        foreach ($edit in $edits) {
            Write-Fixture (Join-Path $package 'install-manifest.json') $sourceManifest
            Set-FixtureManifest $package $edit
            (Invoke-FixtureOperation -Package $package).Code | Should Be 1
            (Test-Path -LiteralPath $homePath) | Should Be $false
        }
    }

    It 'rejects junctions, including a Codex home alias, and changes no external files' {
        $external = Join-Path $sandbox 'external sentinel'
        Write-Fixture (Join-Path $external 'README.md') 'Keep'
        $externalBefore = Get-FixtureSnapshot $external
        $null = [IO.Directory]::CreateDirectory($homePath)
        $junction = Join-Path $homePath 'quality'
        $null = New-Item -ItemType Junction -Path $junction -Target $external
        $result = Invoke-FixtureOperation
        $result.Code | Should Be 1
        $result.Output | Should Match 'Reparse points are unsupported'
        (Invoke-FixtureOperation install @{ CodexHome = $junction }).Output | Should Match 'Reparse points are unsupported'
        (Get-FixtureSnapshot $external) | Should Be $externalBefore
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw')) | Should Be $false
    }

    It 'refuses writes with corrupt ownership or an unfinished transaction' {
        (Invoke-FixtureOperation).Code | Should Be 0
        $state = Join-Path $homePath '.aqw/state.json'
        $originalState = [IO.File]::ReadAllText($state)
        $forged = $originalState | ConvertFrom-Json
        $forged.files[0].destination = 'config.toml'
        Write-Fixture $state ($forged | ConvertTo-Json -Depth 10)
        (Invoke-FixtureOperation uninstall).Output | Should Match 'invalid ownership record'
        Write-Fixture $state $originalState
        $journal = Join-Path $homePath '.aqw/transaction.json'
        $pending = [IO.File]::ReadAllText($journal) | ConvertFrom-Json
        $pending.status = 'prepared'
        Write-Fixture $journal ($pending | ConvertTo-Json -Depth 10)
        $before = Get-FixtureSnapshot $homePath
        (Invoke-FixtureOperation install @{ Update = $true }).Output | Should Match 'unfinished AQW transaction'
        (Get-FixtureSnapshot $homePath) | Should Be $before
    }

    It 'requires matching ownership receipt hashes before working with managed files' {
        (Invoke-FixtureOperation).Code | Should Be 0
        $state = Join-Path $homePath '.aqw/state.json'
        $journal = Join-Path $homePath '.aqw/transaction.json'
        $original = [IO.File]::ReadAllBytes($state)
        $receipt = Get-Content -LiteralPath $journal -Raw | ConvertFrom-Json
        $receipt.stateAfter | Should Be (Get-FileHash -LiteralPath $state).Hash
        [IO.File]::AppendAllText($state, [Environment]::NewLine)
        $before = Get-FixtureSnapshot $homePath
        (Invoke-FixtureOperation uninstall @{ WhatIf = $true }).Output | Should Match 'does not match its transaction receipt'
        (Invoke-FixtureOperation uninstall).Code | Should Be 1
        (Get-FixtureSnapshot $homePath) | Should Be $before
        [IO.File]::WriteAllBytes($state, $original)
        [IO.File]::Delete($journal)
        (Invoke-FixtureOperation uninstall).Output | Should Match 'no transaction receipt'
        (Test-Path -LiteralPath (Join-Path $homePath 'quality/README.md')) | Should Be $true
    }

    It 'reads a verified WO-0002 receipt and preserves upgrade compatibility' {
        (Invoke-FixtureOperation).Code | Should Be 0
        $journal = Join-Path $homePath '.aqw/transaction.json'
        $legacy = Get-Content -LiteralPath $journal -Raw | ConvertFrom-Json
        $legacy.PSObject.Properties.Remove('stateBefore')
        $legacy.PSObject.Properties.Remove('stateAfter')
        Write-Fixture $journal ($legacy | ConvertTo-Json -Depth 10)
        (Invoke-FixtureOperation install @{ WhatIf = $true }).Output | Should Match 'already in the requested state'
        (Invoke-FixtureOperation uninstall).Code | Should Be 0
    }

    It 'preserves the winning receipt when the active journal changes during verification' {
        $package = New-FixturePackage $sandbox
        $module = Import-Module (Join-Path $package 'scripts/Aqw.Installation.psm1') -PassThru -Force
        try {
            & $module {
                function script:Assert-AqwChange {
                    param($Root, $Change)
                    if ($Change.Relative -eq 'quality/README.md') {
                        [IO.File]::WriteAllText([IO.Path]::Combine($Root, '.aqw\transaction.json'), 'External receipt')
                    }
                }
            }
            $failure = try {
                Invoke-AqwInstallation -PackageRoot $package -CodexHome $homePath -Authorize { $true }
                'unexpected success'
            } catch { $_.Exception.Message }
            $failure | Should Match 'Concurrent file change'
        } finally { Remove-Module -ModuleInfo $module }
        [IO.File]::ReadAllText((Join-Path $homePath '.aqw/transaction.json')) | Should Be 'External receipt'
        (Test-Path -LiteralPath (Join-Path $homePath '.aqw/state.json')) | Should Be $false
        (Test-Path -LiteralPath (Join-Path $homePath 'quality/README.md')) | Should Be $false
    }

    It 'rejects a file symlink and leaves the target unchanged' -Skip:(!$fileSymlinkSupported) {
        $external = Join-Path $sandbox 'external.txt'
        Write-Fixture $external 'Leave this unchanged'
        $null = [IO.Directory]::CreateDirectory($homePath)
        $link = Join-Path $homePath 'AGENTS.md'
        $null = New-Item -ItemType SymbolicLink -Path $link -Target $external -ErrorAction Stop
        try {
            $attempt = Invoke-FixtureOperation install @{ WhatIf = $true }
            $attempt.Code | Should Be 1
            $attempt.Output | Should Match 'Reparse points are unsupported'
            (Invoke-FixtureOperation).Code | Should Be 1
            [IO.File]::ReadAllText($external) | Should Be 'Leave this unchanged'
            (Test-Path -LiteralPath (Join-Path $homePath '.aqw')) | Should Be $false
        } finally { [IO.File]::Delete($link) }
    }

    It 'generates a byte-reproducible manifest' {
        $package = New-FixturePackage $sandbox
        $path = Join-Path $package 'install-manifest.json'
        $before = (Get-FileHash -LiteralPath $path).Hash
        Set-FixtureManifest $package { param($m) $m.files[0].sha256 = ('0' * 64) }
        Import-Module (Join-Path $packageRoot 'scripts/Aqw.Installation.psm1') -Force
        Update-AqwManifest -PackageRoot $package
        (Get-FileHash -LiteralPath $path).Hash | Should Be $before
        & (Join-Path $package 'scripts/Update-InstallManifest.ps1')
        (Get-FileHash -LiteralPath $path).Hash | Should Be $before
    }
}
