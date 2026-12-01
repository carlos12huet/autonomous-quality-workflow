Set-StrictMode -Version Latest

$script:Utf8 = [Text.UTF8Encoding]::new($false, $true)
$script:Begin = '<!-- BEGIN AQW MANAGED INSTRUCTIONS -->'
$script:End = '<!-- END AQW MANAGED INSTRUCTIONS -->'
$script:StatePath = '.aqw/state.json'
$script:JournalPath = '.aqw/transaction.json'
$script:UnsafeSegment = '[<>:"|?*\x00-\x1F]|[. ]$|^(?i:CON|PRN|AUX|NUL|COM[0-9\u00B9\u00B2\u00B3]|LPT[0-9\u00B9\u00B2\u00B3])(?:\.|$)'
$script:MatchOptions = if ('System.IO.EnumerationOptions' -as [type]) {
    $options = [IO.EnumerationOptions]::new()
    $options.MatchCasing = [IO.MatchCasing]::CaseInsensitive
    $options.AttributesToSkip = 0
    $options.IgnoreInaccessible = $false
    $options
}

function Assert-AqwWindows {
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
        throw 'This AQW installer supports Windows only.'
    }
}

function Get-AqwSafePath {
    param([string] $Path)

    if ($Path -notmatch '^[A-Za-z]:[\\/]') { throw "Expected a drive-absolute path: $Path" }
    foreach ($segment in ($Path.Substring(3) -split '[\\/]')) {
        if ($segment -in '', '.', '..') { continue }
        if ($segment -match $script:UnsafeSegment) {
            throw "Unsafe Windows path segment: $segment"
        }
    }
    $full = [IO.Path]::GetFullPath($Path)
    $drive = [IO.Path]::GetPathRoot($full)
    $current = $drive
    $missing = $false
    if (([IO.File]::GetAttributes($drive) -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "Reparse points are unsupported: $drive"
    }
    foreach ($part in ($full.Substring($drive.Length) -split '\\')) {
        if (!$part) { continue }
        if (!$missing) {
            if (![IO.Directory]::Exists($current)) { throw "Expected a directory: $current" }
            if ($script:MatchOptions) {
                $candidates = [IO.Directory]::EnumerateFileSystemEntries($current, $part, $script:MatchOptions)
            } else {
                $candidates = [IO.Directory]::EnumerateFileSystemEntries($current)
            }
            $onDisk = $null
            foreach ($candidate in $candidates) {
                if (![IO.Path]::GetFileName($candidate).Equals($part, [StringComparison]::OrdinalIgnoreCase)) { continue }
                if ($onDisk) { throw "Case-insensitive name collision: $current\$part" }
                $onDisk = $candidate
            }
            if ($onDisk) {
                $current = $onDisk
                if (([IO.File]::GetAttributes($current) -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw "Reparse points are unsupported: $current"
                }
                continue
            }
            $candidate = [IO.Path]::Combine($current, $part)
            if ([IO.File]::Exists($candidate) -or [IO.Directory]::Exists($candidate)) {
                throw "Windows path alias is unsupported: $candidate"
            }
            $missing = $true
        }
        $current = [IO.Path]::Combine($current, $part)
    }
    return $current
}

function Join-AqwPath {
    param([string] $Root, [string] $Relative)
    if ($Relative -notmatch '^[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*\z' -or
        ($Relative -split '/' -match $script:UnsafeSegment)) {
        throw "Unsafe package-relative path: $Relative"
    }
    [IO.Path]::Combine($Root, $Relative.Replace('/', '\'))
}

function Get-AqwHash {
    param([byte[]] $Bytes)
    if ($null -eq $Bytes) { return $null }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Read-AqwFileContent {
    param([string] $Path, [switch] $Checked)
    $safe = if ($Checked) { $Path } else { Get-AqwSafePath $Path }
    if ([IO.Directory]::Exists($safe)) { throw "Expected a file, found a directory: $safe" }
    try { return ,([IO.File]::ReadAllBytes($safe)) }
    catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return $null }
}

function ConvertTo-AqwJsonContent {
    param($Object)
    return ,($script:Utf8.GetBytes(($Object | ConvertTo-Json -Depth 10) + [char]10))
}

function Read-AqwJson {
    param([byte[]] $Bytes)
    if ($null -eq $Bytes) { throw 'Required JSON file is missing.' }
    $script:Utf8.GetString($Bytes).TrimStart([char]0xFEFF) | ConvertFrom-Json -ErrorAction Stop
}

function Assert-AqwVersion {
    param($Value)
    if ($Value -isnot [string] -or $Value -notmatch '^(0|[1-9]\d{0,8})(\.(0|[1-9]\d{0,8})){2}\z') {
        throw 'AQW version must have three numeric components.'
    }
}

function Get-AqwDistribution {
    param([string] $PackageRoot, [ValidateSet('Verify', 'Refresh', 'Metadata')] [string] $Mode)

    $manifestPath = Join-AqwPath $PackageRoot 'install-manifest.json'
    $manifestBytes = Read-AqwFileContent $manifestPath
    $manifest = Read-AqwJson $manifestBytes
    Assert-AqwVersion $manifest.version
    if ($manifest.project -cne 'autonomous-quality-workflow' -or $manifest.destination_root -cne ('$' + '{CODEX_HOME}')) {
        throw 'Unexpected package identity or destination root.'
    }
    if ($manifest.files -isnot [array] -or $manifest.files.Count -ne 19) {
        throw 'This distribution schema requires the 19 AQW destinations.'
    }
    $versionBytes = Read-AqwFileContent (Join-AqwPath $PackageRoot 'VERSION')
    if ($null -eq $versionBytes -or $script:Utf8.GetString($versionBytes).Trim() -cne $manifest.version) {
        throw 'VERSION does not match install-manifest.json.'
    }
    $entries = @{}
    $agentsEntry = $null
    foreach ($entry in $manifest.files) {
        if ($entry.source -isnot [string] -or $entry.destination -isnot [string] -or $entry.action -isnot [string]) {
            throw 'Manifest paths and actions must be strings.'
        }
        $inputPath = Join-AqwPath $PackageRoot $entry.source
        $null = Join-AqwPath $PackageRoot $entry.destination
        if ($entries.ContainsKey($entry.destination)) { throw "Duplicate destination: $($entry.destination)" }
        switch -CaseSensitive ($entry.action) {
            'copy' {
                if ($entry.source -cne $entry.destination -or
                    $entry.destination -cnotmatch '^(quality/README\.md|quality/(policies|profiles|templates)/[A-Za-z0-9_.-]+\.md|skills/quality-bootstrap/(SKILL\.md|agents/openai\.yaml|references/[A-Za-z0-9_.-]+\.md))\z') {
                    throw "Unsupported copy destination: $($entry.destination)"
                }
            }
            'merge-section' {
                if ($entry.destination -cne 'AGENTS.md' -or $entry.source -cne 'instructions/AGENTS.aqw.md' -or
                    $entry.section_heading -isnot [string] -or $entry.legacy_section_heading -isnot [string] -or
                    $entry.section_heading -notmatch '^[\w ()-]+\z' -or
                    $entry.legacy_section_heading -notmatch '^[\w ()-]+\z' -or
                    $entry.section_heading -eq $entry.legacy_section_heading) {
                    throw 'Invalid AGENTS.md merge declaration.'
                }
                $agentsEntry = $entry
            }
            default { throw "Unknown manifest action: $($entry.action)" }
        }
        if ($Mode -ne 'Refresh' -and ($null -eq $entry.PSObject.Properties['sha256'] -or
            $entry.sha256 -isnot [string] -or $entry.sha256 -cnotmatch '^[a-f0-9]{64}\z')) {
            throw "Missing or invalid SHA-256: $($entry.source)"
        }
        $payload = $null
        if ($Mode -ne 'Metadata') {
            $payload = Read-AqwFileContent $inputPath
            if ($null -eq $payload) { throw "Missing payload: $($entry.source)" }
            $digest = Get-AqwHash $payload
            if ($Mode -eq 'Verify' -and $digest -cne $entry.sha256) { throw "Payload SHA-256 mismatch: $($entry.source)" }
            if ($Mode -eq 'Refresh') { $entry | Add-Member -NotePropertyName sha256 -NotePropertyValue $digest -Force }
        }
        $entries[$entry.destination] = [pscustomobject]@{ Definition = $entry; Bytes = $payload }
    }
    if ($null -eq $agentsEntry) { throw 'Missing AGENTS.md merge declaration.' }
    return [pscustomobject]@{ Manifest = $manifest; Entries = $entries; ManifestBytes = $manifestBytes; Path = $manifestPath }
}

function Read-AqwState {
    param([byte[]] $Bytes, $Distribution)

    if ($null -eq $Bytes) { return $null }
    $state = Read-AqwJson $Bytes
    Assert-AqwVersion $state.version
    if ($state.schema -isnot [int] -and $state.schema -isnot [long]) { throw 'Invalid AQW state schema.' }
    if ($state.schema -ne 1 -or $state.project -cne 'autonomous-quality-workflow' -or
        $state.agentsCreated -isnot [bool] -or $state.files -isnot [array] -or !$state.files.Count) {
        throw 'Invalid AQW ownership state.'
    }
    $unique = @{}
    foreach ($record in $state.files) {
        if ($record.destination -isnot [string] -or !$Distribution.Entries.ContainsKey($record.destination) -or
            $unique.ContainsKey($record.destination) -or $record.action -isnot [string] -or
            $record.sha256 -isnot [string] -or $record.sha256 -cnotmatch '^[a-f0-9]{64}\z') {
            throw 'Unknown, duplicate or invalid ownership record.'
        }
        $definition = $Distribution.Entries[$record.destination].Definition
        if ($record.destination -cne $definition.destination -or $record.action -cne $definition.action) {
            throw "Ownership record does not match manifest: $($record.destination)"
        }
        $unique[$record.destination] = $record
    }
    return $state
}

function Read-AqwInstructionFile {
    param([byte[]] $Bytes)

    $encoding = $script:Utf8
    $offset = 0
    $text = ''
    if ($null -ne $Bytes -and $Bytes.Length) {
        $prefix = [BitConverter]::ToString($Bytes, 0, [Math]::Min(4, $Bytes.Length))
        switch -Regex ($prefix) {
            '^FF-FE-00-00|^00-00-FE-FF' { throw 'UTF-32 AGENTS.md is unsupported.' }
            '^EF-BB-BF' { $offset = 3; break }
            '^FF-FE' { $encoding = [Text.UnicodeEncoding]::new($false, $true, $true); $offset = 2; break }
            '^FE-FF' { $encoding = [Text.UnicodeEncoding]::new($true, $true, $true); $offset = 2; break }
        }
        $text = $encoding.GetString($Bytes, $offset, $Bytes.Length - $offset)
        if ($text.Contains([string][char]0)) { throw 'Unsupported AGENTS.md encoding or NUL byte.' }
    }
    $prefixBytes = [byte[]]::new($offset)
    if ($offset) { [Array]::Copy($Bytes, $prefixBytes, $offset) }
    $linebreak = [regex]::Match($text, '\r\n|\n|\r')
    $newline = if ($linebreak.Success) { $linebreak.Value } else { [Environment]::NewLine }
    $marker = [regex]::Escape($script:Begin) + '|' + [regex]::Escape($script:End)
    $markers = [regex]::Matches($text, $marker, [Text.RegularExpressions.RegexOptions]::IgnoreCase)
    $startOfLine = '(?:\A|(?<=[\r\n]))'
    $block = [regex]::Match($text, $startOfLine + [regex]::Escape($script:Begin) +
        '(?:\r\n|\n|\r).*?' + $startOfLine + [regex]::Escape($script:End) + '(?:\r\n|\n|\r|\z)',
        [Text.RegularExpressions.RegexOptions]::Singleline)
    if ($markers.Count -ne 0 -and ($markers.Count -ne 2 -or !$block.Success)) {
        throw 'AGENTS.md has ambiguous or malformed AQW delimiters.'
    }
    $outside = if ($block.Success) { $text.Remove($block.Index, $block.Length) } else { $text }
    return [pscustomobject]@{ Encoding = $encoding; Prefix = $prefixBytes; Text = $text; Newline = $newline
        Block = $block; Outside = $outside }
}

function Get-AqwAgentsChange {
    param([byte[]] $Before, $Item, $Record, [bool] $AgentsCreated, [switch] $Uninstall)

    $agents = Read-AqwInstructionFile $Before
    $entry = $Item.Definition
    $heading = [regex]::Escape($entry.section_heading)
    $legacy = [regex]::Escape($entry.legacy_section_heading)
    $outside = $agents.Outside
    if ($Record) {
        if (!$agents.Block.Success -or (Get-AqwHash ($agents.Encoding.GetBytes($agents.Block.Value))) -cne $Record.sha256) {
            throw 'Managed AQW block is missing or modified in AGENTS.md.'
        }
    } elseif ($agents.Block.Success) {
        throw 'AGENTS.md has an AQW managed block with no matching ownership record.'
    }
    if (!$Uninstall -and $outside -match "(?:\A|(?<=[\r\n]))[ ]{0,3}#{1,6}[ \t]+($heading|$legacy)[ \t#]*(?=[\r\n]|\z)") {
        throw 'Unmanaged AQW instructions in AGENTS.md require manual resolution.'
    }
    if ($Uninstall) {
        if ($AgentsCreated -and !$outside.Length -and !$agents.Prefix.Length) { return $null }
        return [pscustomobject]@{ Bytes = [byte[]]($agents.Prefix + $agents.Encoding.GetBytes($outside)) }
    }
    $body = $script:Utf8.GetString($Item.Bytes).TrimStart([char]0xFEFF).TrimEnd([char]10, [char]13)
    if (($body -split '\r\n|\n|\r', 2)[0] -cne "# $($entry.section_heading)" -or
        $body.Contains($script:Begin) -or $body.Contains($script:End) -or $body.Contains([string][char]0)) {
        throw 'AGENTS.md payload has an invalid heading or delimiter.'
    }
    $newline = $agents.Newline
    if ($agents.Block.Success) { $newline = [regex]::Match($agents.Block.Value, '\r\n|\n|\r').Value }
    $body = [regex]::Replace($body, '\r\n|\n|\r', $newline)
    $block = $script:Begin + $newline + $body + $newline + $script:End + $newline
    $merged = if ($agents.Block.Success) {
        $agents.Text.Remove($agents.Block.Index, $agents.Block.Length).Insert($agents.Block.Index, $block)
    } else {
        $block + $agents.Text
    }
    return [pscustomobject]@{
        Bytes = [byte[]]($agents.Prefix + $agents.Encoding.GetBytes($merged))
        Hash = Get-AqwHash ($agents.Encoding.GetBytes($block))
    }
}

function Get-AqwChange {
    param([string] $Relative, [byte[]] $Before, [byte[]] $After)
    [pscustomobject]@{
        Relative = $Relative; Before = $Before; After = $After
        BeforeHash = Get-AqwHash $Before
        AfterHash = Get-AqwHash $After
    }
}

function Assert-AqwStateReceipt {
    param($Journal, [byte[]] $StateBytes)

    $actual = Get-AqwHash $StateBytes
    if (!$Journal) {
        if ($actual) { throw 'AQW ownership state has no transaction receipt.' }
        return
    }
    $hasBefore = $null -ne $Journal.PSObject.Properties['stateBefore']
    $hasAfter = $null -ne $Journal.PSObject.Properties['stateAfter']
    if ($hasBefore -or $hasAfter) {
        if (!$hasBefore -or !$hasAfter) { throw 'Incomplete AQW transaction state hashes.' }
        $expected = if ($Journal.status -eq 'committed') { $Journal.stateAfter } else { $Journal.stateBefore }
    } else {
        # WO-0002 receipts recorded state hashes as an entry in the transaction inventory.
        $records = @($Journal.files | Where-Object destination -CEQ $script:StatePath)
        if ($records.Count -gt 1) { throw 'Ambiguous legacy AQW state receipt.' }
        if (!$records.Count -and ($actual -or $Journal.status -eq 'committed')) {
            throw 'Legacy AQW receipt cannot verify ownership. Review archived receipts before resuming.'
        }
        $expected = $null
        if ($records.Count) {
            $expected = if ($Journal.status -eq 'committed') { $records[0].after } else { $records[0].before }
        }
    }
    if ($actual -cne $expected) { throw 'AQW ownership state does not match its transaction receipt.' }
}

function Get-AqwPlan {
    param([string] $Root, $Distribution, [switch] $Update, [switch] $Uninstall)

    $journalBytes = Read-AqwFileContent (Join-AqwPath $Root $script:JournalPath)
    $journal = $null
    if ($null -ne $journalBytes) {
        $journal = Read-AqwJson $journalBytes
        if ($journal.project -cne 'autonomous-quality-workflow' -or $journal.schema -ne 1 -or
            $journal.id -cnotmatch '^[a-f0-9]{32}\z' -or $journal.backup -cne ".aqw/backups/$($journal.id)") {
            throw 'Unrecognized AQW transaction metadata.'
        }
        if ($journal.status -notin 'committed', 'rolled-back') {
            throw 'An unfinished AQW transaction requires review. Inspect .aqw/transaction.json and its backups before resuming.'
        }
    }
    $stateBytes = Read-AqwFileContent (Join-AqwPath $Root $script:StatePath)
    $state = Read-AqwState $stateBytes $Distribution
    Assert-AqwStateReceipt $journal $stateBytes
    $version = $Distribution.Manifest.version
    if ($Update -and !$state) { throw 'No managed AQW installation to update.' }
    if ($state -and !$Uninstall -and [version]$version -lt [version]$state.version) { throw 'AQW downgrades are unsupported.' }

    $owned = @{}
    $agentsCreated = $false
    if ($state) {
        foreach ($record in $state.files) { $owned[$record.destination] = $record }
        $agentsCreated = $state.agentsCreated
    }
    $checks = [Collections.Generic.List[object]]::new()
    $records = [Collections.Generic.List[object]]::new()
    $conflicts = [Collections.Generic.List[string]]::new()
    foreach ($item in $Distribution.Manifest.files) {
        $relative = $item.destination
        $record = $owned[$relative]
        if ($Uninstall -and !$record) { continue }
        try {
            $before = Read-AqwFileContent (Join-AqwPath $Root $relative)
            $after = $null
            $hash = $null
            if ($item.action -eq 'merge-section') {
                if ($Uninstall -and $null -eq $before) {
                    $checks.Add((Get-AqwChange $relative $null $null))
                    continue
                }
                if (!$record) { $agentsCreated = $null -eq $before }
                $merged = Get-AqwAgentsChange $before $Distribution.Entries[$relative] $record $agentsCreated -Uninstall:$Uninstall
                if ($merged) {
                    $after = $merged.Bytes
                    if (!$Uninstall) { $hash = $merged.Hash }
                }
            } else {
                $actual = Get-AqwHash $before
                if ($record -and $actual -cne $record.sha256 -and !($Uninstall -and $null -eq $before)) {
                    throw 'Managed file is missing or locally modified.'
                }
                if (!$record -and $null -ne $before) { throw 'Existing file is not owned by AQW.' }
                if (!$Uninstall) {
                    $after = $Distribution.Entries[$relative].Bytes
                    $hash = $item.sha256
                }
            }
            $checks.Add((Get-AqwChange $relative $before $after))
            if (!$Uninstall) {
                $records.Add([ordered]@{ destination = $relative; action = $item.action; sha256 = $hash })
            }
        } catch {
            $conflicts.Add("$($relative): $($_.Exception.Message)")
            if ($Uninstall) { $records.Add($record) }
        }
    }

    $writes = @($checks | Where-Object { $_.BeforeHash -cne $_.AfterHash })
    $stateAfter = $stateBytes
    if ($Uninstall -and $state -and !$records.Count) {
        $stateAfter = $null
    } elseif ((!$Uninstall -and !$conflicts.Count) -or ($Uninstall -and $records.Count)) {
        $stateVersion = if ($Uninstall) { $state.version } else { $version }
        if (!$state -or $state.version -cne $stateVersion -or $writes.Count -or $records.Count -ne $owned.Count) {
            $stateAfter = ConvertTo-AqwJsonContent ([ordered]@{
                schema = 1; project = 'autonomous-quality-workflow'; version = $stateVersion
                agentsCreated = $agentsCreated; files = $records.ToArray()
            })
        }
    }
    if (!$Update -and !$Uninstall -and $state -and ($writes.Count -or $state.version -cne $version)) {
        $conflicts.Add("AQW $($state.version) is installed. Use -Update to apply package $version.")
    }
    return [pscustomobject]@{
        Writes = $writes; Verify = $checks.ToArray(); Conflicts = $conflicts.ToArray()
        State = Get-AqwChange $script:StatePath $stateBytes $stateAfter
        JournalHash = Get-AqwHash $journalBytes
        InstalledVersion = if ($state) { $state.version } else { 'none' }
    }
}

function New-AqwDirectory {
    param([string] $Path, [Collections.Generic.List[string]] $Created)

    $safe = Get-AqwSafePath $Path
    if ([IO.Directory]::Exists($safe)) { return }
    if ([IO.File]::Exists($safe)) { throw "Expected a directory: $safe" }
    New-AqwDirectory ([IO.Path]::GetDirectoryName($safe)) $Created
    $safe = Get-AqwSafePath $safe
    if (![IO.Directory]::Exists($safe)) {
        $null = [IO.Directory]::CreateDirectory($safe)
        if ($null -ne $Created) { $Created.Add($safe) }
    }
}

function Set-AqwFile {
    param([string] $Path, [byte[]] $Bytes, $ExpectedHash, [Collections.Generic.List[string]] $Created)

    $safe = Get-AqwSafePath $Path
    if ($ExpectedHash -ne (Get-AqwHash (Read-AqwFileContent $safe -Checked))) { throw "Concurrent file change: $safe" }
    if ($null -eq $Bytes) {
        if ($ExpectedHash) { [IO.File]::Delete((Get-AqwSafePath $safe)) }
        return
    }

    $parent = [IO.Path]::GetDirectoryName($safe)
    if (![IO.Directory]::Exists($parent)) { New-AqwDirectory $parent $Created }
    $temporary = Get-AqwSafePath (Join-AqwPath $parent ('.aqw-' + [guid]::NewGuid().ToString('N') + '.tmp'))
    $stream = [IO.File]::Open($temporary, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        try { $stream.Write($Bytes, 0, $Bytes.Length); $stream.Flush($true) }
        finally { $stream.Dispose() }
        $safe = Get-AqwSafePath $safe
        if ($ExpectedHash -ne (Get-AqwHash (Read-AqwFileContent $safe -Checked))) { throw "Concurrent file change: $safe" }
        if ($ExpectedHash) { [IO.File]::Replace($temporary, $safe, [NullString]::Value) }
        else { [IO.File]::Move($temporary, $safe) }
        $temporary = $null
    } finally {
        if ($temporary) {
            $temporary = Get-AqwSafePath $temporary
            if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
        }
    }
}

function Update-AqwManifest {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [string] $PackageRoot)
    Assert-AqwWindows
    $distribution = Get-AqwDistribution (Get-AqwSafePath $PackageRoot) Refresh
    $beforeHash = Get-AqwHash $distribution.ManifestBytes
    $manifest = $distribution.Manifest
    $lines = @(
        '{'
        ('  "project": ' + (ConvertTo-Json -InputObject $manifest.project -Compress) + ',')
        ('  "version": ' + (ConvertTo-Json -InputObject $manifest.version -Compress) + ',')
        ('  "destination_root": ' + (ConvertTo-Json -InputObject $manifest.destination_root -Compress) + ',')
        '  "files": ['
        (@($manifest.files | ForEach-Object { '    ' + (ConvertTo-Json -InputObject $_ -Depth 10 -Compress) }) -join (',' + [char]10))
        '  ]'
        '}'
        ''
    )
    $after = $script:Utf8.GetBytes(($lines -join [char]10))
    if ($beforeHash -cne (Get-AqwHash $after) -and $PSCmdlet.ShouldProcess($distribution.Path, 'Regenerate AQW manifest hashes')) {
        Set-AqwFile $distribution.Path $after $beforeHash
    }
}

function Assert-AqwChange {
    param([string] $Root, $Change)
    $actual = Get-AqwHash (Read-AqwFileContent (Join-AqwPath $Root $Change.Relative))
    if ($actual -cne $Change.AfterHash) { throw "Verification mismatch: $($Change.Relative)" }
}

function Write-AqwJournal {
    param([string] $Root, $Journal, $Receipt)
    $contents = ConvertTo-AqwJsonContent $Journal
    $hash = Get-AqwHash $contents
    Set-AqwFile (Join-AqwPath $Root "$($Journal.backup)/transaction.json") $contents $Receipt.ArchivedHash
    $Receipt.ArchivedHash = $hash
    Set-AqwFile (Join-AqwPath $Root $script:JournalPath) $contents $Receipt.ActiveHash
    $Receipt.ActiveHash = $hash
}

function Invoke-AqwTransaction {
    param([string] $Root, $Plan, [string] $Operation)

    $transaction = [guid]::NewGuid().ToString('N')
    $backup = ".aqw/backups/$transaction"
    $changes = @($Plan.Writes)
    $stateChanges = $Plan.State.BeforeHash -cne $Plan.State.AfterHash
    if ($stateChanges) { $changes += $Plan.State }
    $inventory = [Collections.Generic.List[object]]::new()
    $applied = [Collections.Generic.List[object]]::new()
    $created = [Collections.Generic.List[string]]::new()
    $inFlight = $null
    $receipt = @{ ActiveHash = $Plan.JournalHash; ArchivedHash = $null }
    $journal = [ordered]@{
        schema = 1; project = 'autonomous-quality-workflow'
        id = $transaction; operation = $Operation; status = 'prepared'
        startedUtc = [DateTime]::UtcNow.ToString('o'); backup = $backup
        files = @(); error = $null; rollbackErrors = @()
        stateBefore = $Plan.State.BeforeHash; stateAfter = $Plan.State.AfterHash
    }
    try {
        foreach ($change in $changes) {
            $name = if ($null -ne $change.Before) {
                $file = '{0:d3}.bak' -f $inventory.Count
                $path = Join-AqwPath $Root "$backup/$file"
                Set-AqwFile $path $change.Before $null
                if ((Get-AqwHash (Read-AqwFileContent $path)) -cne $change.BeforeHash) {
                    throw "Backup verification mismatch: $($change.Relative)"
                }
                $file
            } else { $null }
            $inventory.Add([ordered]@{ destination = $change.Relative; backupFile = $name
                before = $change.BeforeHash; after = $change.AfterHash })
        }
        $journal.files = $inventory.ToArray()
        Write-AqwJournal $Root $journal $receipt

        foreach ($change in $Plan.Writes) {
            $inFlight = $change
            Set-AqwFile (Join-AqwPath $Root $change.Relative) $change.After $change.BeforeHash $created
            $applied.Add($change)
            $inFlight = $null
        }
        foreach ($check in $Plan.Verify) { Assert-AqwChange $Root $check }
        if ($stateChanges) {
            $change = $Plan.State
            $inFlight = $change
            Set-AqwFile (Join-AqwPath $Root $change.Relative) $change.After $change.BeforeHash $created
            $applied.Add($change)
            $inFlight = $null
        }
        Assert-AqwChange $Root $Plan.State
        $journal.status = 'committed'
        Write-AqwJournal $Root $journal $receipt
    } catch {
        $failure = $_.Exception.Message
        $rollbackErrors = [Collections.Generic.List[string]]::new()
        if ($inFlight) {
            try {
                $actual = Get-AqwHash (Read-AqwFileContent (Join-AqwPath $Root $inFlight.Relative))
                if ($actual -ceq $inFlight.AfterHash) { $applied.Add($inFlight) }
                elseif ($actual -cne $inFlight.BeforeHash) { throw 'Unexpected bytes after the failed write.' }
            } catch { $rollbackErrors.Add("$($inFlight.Relative): $($_.Exception.Message)") }
        }
        for ($index = $applied.Count - 1; $index -ge 0; $index--) {
            $change = $applied[$index]
            try {
                $path = Join-AqwPath $Root $change.Relative
                Set-AqwFile $path $change.Before $change.AfterHash
                if ((Get-AqwHash (Read-AqwFileContent $path)) -cne $change.BeforeHash) {
                    throw 'Restored bytes failed verification.'
                }
            } catch { $rollbackErrors.Add("$($change.Relative): $($_.Exception.Message)") }
        }
        for ($index = $created.Count - 1; $index -ge 0; $index--) {
            try {
                $directory = Get-AqwSafePath $created[$index]
                if ([IO.Directory]::Exists($directory) -and !@([IO.Directory]::EnumerateFileSystemEntries($directory)).Count) {
                    [IO.Directory]::Delete($directory, $false)
                }
            } catch { $rollbackErrors.Add($_.Exception.Message) }
        }
        $journal.status = if ($rollbackErrors.Count) { 'rollback-partial' } else { 'rolled-back' }
        $journal.files = $inventory.ToArray()
        $journal.error = $failure
        $journal.rollbackErrors = $rollbackErrors.ToArray()
        $journalMessage = 'Inspect .aqw/transaction.json for recovery evidence.'
        try { Write-AqwJournal $Root $journal $receipt }
        catch {
            $archiveError = $_.Exception.Message
            try {
                $path = Join-AqwPath $Root $script:JournalPath
                Set-AqwFile $path (ConvertTo-AqwJsonContent $journal) $receipt.ActiveHash
                $journalMessage = "Recovery evidence is in .aqw/transaction.json. Archive unavailable: $archiveError"
            } catch { $journalMessage = "Could not save transaction evidence: $($_.Exception.Message)" }
        }
        throw "AQW transaction $($journal.status): $failure. $journalMessage"
    }
}

function Show-AqwPlan {
    param($Plan, [bool] $Uninstall)
    Write-Information -InformationAction Continue -MessageData "Installed AQW version: $($Plan.InstalledVersion)"
    foreach ($write in @($Plan.Writes) + @($Plan.State)) {
        if ($write.BeforeHash -ceq $write.AfterHash) { continue }
        $action = if (!$write.BeforeHash) { 'CREATE' } elseif (!$write.AfterHash) { 'REMOVE' } else { 'UPDATE' }
        Write-Information -InformationAction Continue -MessageData "$action $($write.Relative)"
    }
    foreach ($issue in $Plan.Conflicts) {
        $action = if ($Uninstall) { 'PRESERVE' } else { 'CONFLICT' }
        Write-Warning "$action $issue"
    }
}

function Invoke-AqwInstallation {
    param([string] $PackageRoot, [string] $CodexHome, [switch] $Update, [switch] $Uninstall, [scriptblock] $Authorize)

    Assert-AqwWindows
    if (!$CodexHome) { $CodexHome = $env:CODEX_HOME }
    if (!$CodexHome) { $CodexHome = [IO.Path]::Combine($env:USERPROFILE, '.codex') }
    if (($CodexHome -split '[\\/]') -contains '..') { throw 'Parent traversal in Codex home is unsupported.' }
    $root = Get-AqwSafePath $CodexHome
    $package = Get-AqwSafePath $PackageRoot
    if ($root -eq [IO.Path]::GetPathRoot($root) -or $root -eq $package -or
        $root.StartsWith($package + '\', [StringComparison]::OrdinalIgnoreCase) -or
        $package.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Codex home must be separate from the distribution and must not be a drive root.'
    }
    if (![IO.Directory]::Exists([IO.Path]::GetDirectoryName($root))) {
        throw 'The parent directory of Codex home must already exist.'
    }
    $mode = if ($Uninstall) { 'Metadata' } else { 'Verify' }
    $distribution = Get-AqwDistribution $package $mode
    $operation = if ($Uninstall) { 'Uninstall AQW' } elseif ($Update) { 'Update AQW' } else { 'Install AQW' }
    $plan = Get-AqwPlan $root $distribution -Update:$Update -Uninstall:$Uninstall
    Show-AqwPlan $plan $Uninstall
    if (!$Uninstall -and $plan.Conflicts.Count) { throw 'AQW precheck found conflicts. No changes applied.' }
    if (!$plan.Writes.Count -and $plan.State.BeforeHash -ceq $plan.State.AfterHash) {
        if ($plan.Conflicts.Count) { throw 'AQW ownership retained for preserved files.' }
        Write-Information -InformationAction Continue -MessageData 'AQW is already in the requested state.'
        return
    }
    if ($null -eq $Authorize -or !(& $Authorize $root $operation)) { return }

    $lockPath = Join-AqwPath $root '.aqw/operation.lock'
    New-AqwDirectory ([IO.Path]::GetDirectoryName($lockPath))
    $lock = [IO.File]::Open((Get-AqwSafePath $lockPath), [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    try {
        $lockedPlan = Get-AqwPlan $root $distribution -Update:$Update -Uninstall:$Uninstall
        $preview = @($plan.Writes) + @($plan.State)
        $locked = @($lockedPlan.Writes) + @($lockedPlan.State)
        if ((ConvertTo-Json -InputObject @($preview | Select-Object Relative, BeforeHash, AfterHash) -Compress) -cne
            (ConvertTo-Json -InputObject @($locked | Select-Object Relative, BeforeHash, AfterHash) -Compress) -or
            ($plan.Conflicts -join [char]10) -cne ($lockedPlan.Conflicts -join [char]10) -or
            $plan.JournalHash -cne $lockedPlan.JournalHash) {
            throw 'The destination changed after planning. Review a fresh plan.'
        }
        Invoke-AqwTransaction $root $lockedPlan $operation
        if ($lockedPlan.Conflicts.Count) { throw 'AQW uninstall is partial. Preserved files remain recorded as owned.' }
        Write-Information -InformationAction Continue -MessageData "$operation completed."
    } finally { $lock.Dispose() }
}

Export-ModuleMember -Function Invoke-AqwInstallation, Update-AqwManifest
