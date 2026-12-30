<#
.SYNOPSIS
    QuietPatch - Unattended, single-command security & application updater for Windows with progress display.

.DESCRIPTION
    - Runs user-space updaters (Scoop, VS Code extensions, and user-writable Python/npm)
      before elevating once to Administrator.
    - Respects user-defined package exclusions from exclusions.txt (via automatic
      WinGet/Chocolatey pinning + filtering).
    - Resolves system tools from explicit Windows paths and refuses to run user-writable
      binaries while elevated to Administrator.
    - Snapshots running GUI apps before updates and automatically reopens any that were
      closed during updates (non-elevated via explorer.exe).
    - Shows live progress bars (Write-Progress + native WinGet/Chocolatey download progress).
    - Updates Microsoft Defender signatures, WinGet (winget + msstore), Microsoft Store (MDM),
      Chocolatey, WSL2, developer tools, and Windows OS/Security Updates.
    - Pauses at the end so you can review the summary (unless -NoPause is specified).

.PARAMETER SkipWindowsUpdate
    Skip scanning/installing Windows OS updates (faster for quick app sweeps).

.PARAMETER IncludeUnknown
    Pass --include-unknown to winget upgrade (still respects exclusions.txt).

.PARAMETER NoPause
    Exit immediately at the end without waiting for Enter. (Alias: -AutoClose)

.PARAMETER NoElevate
    Run without requesting Administrator privileges.

.PARAMETER ElevatedChild
    Internal flag used after single-prompt UAC elevation.

.PARAMETER SkipUserTools
    Internal flag indicating user-space tools already ran prior to elevation.

.PARAMETER Version
    Print the QuietPatch version and exit.
#>
[CmdletBinding()]
param(
    [switch]$SkipWindowsUpdate,
    [switch]$IncludeUnknown,
    [Alias('AutoClose')]
    [switch]$NoPause,
    [switch]$NoElevate,
    [switch]$ElevatedChild,
    [switch]$SkipUserTools,
    [switch]$Version
)

$script:QuietPatchVersion = '1.2.0'

if ($Version) {
    Write-Output "QuietPatch v$script:QuietPatchVersion"
    exit 0
}

$ErrorActionPreference = 'Continue'
$script:NativeProgramFiles = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList $identity
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-DirectoryIsAdminOnly {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$DirectoryPath
    )

    if (-not (Test-Path -LiteralPath $DirectoryPath -PathType Container)) {
        return $false
    }

    # Trusted admin/system SIDs allowed to hold write permissions (locale-independent):
    # SYSTEM, BUILTIN\Administrators, NT SERVICE\TrustedInstaller
    $trustedAdminSids = @(
        'S-1-5-18',
        'S-1-5-32-544',
        'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
    )

    # Exact write/delete/ACL-change/generic-write bits only.
    # Deliberately excludes ReadAndExecute, ReadControl, ReadAttributes, ReadEA, and Synchronize
    # because composite flags like Modify/FullControl would falsely match read-only ACEs.
    $unsafeMask = (
        0x00000002 -bor  # WriteData / CreateFiles
        0x00000004 -bor  # AppendData / CreateDirectories
        0x00000010 -bor  # WriteExtendedAttributes
        0x00000040 -bor  # DeleteSubdirectoriesAndFiles
        0x00000100 -bor  # WriteAttributes
        0x00010000 -bor  # Delete
        0x00040000 -bor  # ChangePermissions (WRITE_DAC)
        0x00080000 -bor  # TakeOwnership (WRITE_OWNER)
        0x10000000 -bor  # GENERIC_ALL
        0x40000000       # GENERIC_WRITE
    )

    try {
        $acl = Get-Acl -LiteralPath $DirectoryPath -ErrorAction Stop
        foreach ($rule in $acl.Access) {
            if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) {
                continue
            }

            # Ignore InheritOnly ACEs (e.g. CREATOR OWNER on Program Files) because they do not
            # grant permissions on this directory itself.
            if (($rule.PropagationFlags -band [System.Security.AccessControl.PropagationFlags]::InheritOnly) -ne 0) {
                continue
            }

            $rightsValue = [int]$rule.FileSystemRights
            if (($rightsValue -band $unsafeMask) -eq 0) {
                continue
            }

            $sidValue = $null
            try {
                if ($rule.IdentityReference -is [System.Security.Principal.SecurityIdentifier]) {
                    $sidValue = $rule.IdentityReference.Value
                } else {
                    $sidValue = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value
                }
            } catch {
                $null = $_ # Fail closed on unresolvable identity holding write rights
                return $false
            }

            if ($trustedAdminSids -notcontains $sidValue) {
                return $false
            }
        }
        return $true
    } catch {
        $null = $_ # Fail closed if ACL cannot be read
        return $false
    }
}

function Test-IsProtectedPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $false
    }

    try {
        $fullPath = [System.IO.Path]::GetFullPath($Path)
    } catch {
        $null = $_ # Invalid path cannot be trusted
        return $false
    }

    $protectedRoots = @()
    if ($env:SystemRoot) { $protectedRoots += $env:SystemRoot }
    if ($env:ProgramW6432) { $protectedRoots += $env:ProgramW6432 }
    if ($env:ProgramFiles) { $protectedRoots += $env:ProgramFiles }
    $programFilesX86 = ${env:ProgramFiles(x86)}
    if ($programFilesX86) { $protectedRoots += $programFilesX86 }

    foreach ($root in $protectedRoots) {
        try {
            $normalizedRoot = [System.IO.Path]::GetFullPath($root).TrimEnd('\') + '\'
            if ($fullPath.StartsWith($normalizedRoot, [StringComparison]::OrdinalIgnoreCase)) {
                return $true
            }
        } catch {
            $null = $_ # Ignore malformed environment variable root
        }
    }

    if ($env:ProgramData) {
        try {
            $chocoRoot = [System.IO.Path]::GetFullPath((Join-Path -Path $env:ProgramData -ChildPath 'chocolatey')).TrimEnd('\') + '\'
            if ($fullPath.StartsWith($chocoRoot, [StringComparison]::OrdinalIgnoreCase)) {
                $parentDir = Split-Path -Path $fullPath -Parent
                if ($parentDir -and (Test-DirectoryIsAdminOnly -DirectoryPath $parentDir)) {
                    return $true
                }
            }
        } catch {
            $null = $_ # Fail closed if ProgramData check fails
        }
    }

    return $false
}

function Resolve-SafeSystemTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$RelativePath
    )

    if (-not $env:SystemRoot) {
        return $null
    }

    $candidate = Join-Path -Path $env:SystemRoot -ChildPath $RelativePath
    if (Test-Path -LiteralPath $candidate -PathType Leaf) {
        return $candidate
    }
    return $null
}

function Resolve-SafeWinget {
    [CmdletBinding()]
    param()

    if ($env:LOCALAPPDATA) {
        $aliasPath = Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path -LiteralPath $aliasPath) {
            try {
                $item = Get-Item -LiteralPath $aliasPath -Force -ErrorAction Stop
                $isReparse = ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
                if ($item.Length -eq 0 -and $isReparse -and [string]::IsNullOrEmpty($item.LinkType)) {
                    return $aliasPath
                }
            } catch {
                $null = $_ # Fall through to ProgramFiles\WindowsApps lookup
            }
        }
    }

    if ($script:NativeProgramFiles) {
        $pkgPattern = Join-Path -Path $script:NativeProgramFiles -ChildPath 'WindowsApps\Microsoft.DesktopAppInstaller_*\winget.exe'
        try {
            $found = Get-ChildItem -Path $pkgPattern -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found -and $found.FullName) {
                return $found.FullName
            }
        } catch {
            $null = $_ # WindowsApps directory may deny enumeration
        }
    }

    return $null
}

function Resolve-SafeCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,
        [switch]$RequireProtected
    )

    $cmd = $null
    try {
        $cmd = Get-Command -Name $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    } catch {
        $null = $_ # Ignore inaccessible PATH entries
    }

    if (-not $cmd -or [string]::IsNullOrWhiteSpace($cmd.Source)) {
        return [PSCustomObject]@{
            Path        = $null
            BlockedPath = $null
        }
    }

    if ($RequireProtected -and -not (Test-IsProtectedPath -Path $cmd.Source)) {
        return [PSCustomObject]@{
            Path        = $null
            BlockedPath = $cmd.Source
        }
    }

    return [PSCustomObject]@{
        Path        = $cmd.Source
        BlockedPath = $null
    }
}

# Load exclusions from %LOCALAPPDATA%\QuietPatch\exclusions.txt first, then script folder
$userDataDir = Join-Path -Path $env:LOCALAPPDATA -ChildPath 'QuietPatch'
$userExclusionsFile = Join-Path -Path $userDataDir -ChildPath 'exclusions.txt'
$localExclusionsFile = Join-Path -Path $PSScriptRoot -ChildPath 'exclusions.txt'
$exclusionsFile = if (Test-Path -LiteralPath $userExclusionsFile -PathType Leaf) {
    $userExclusionsFile
} else {
    $localExclusionsFile
}

$script:ExcludedPatterns = @()
if (Test-Path -LiteralPath $exclusionsFile -PathType Leaf) {
    $script:ExcludedPatterns = @(
        Get-Content -LiteralPath $exclusionsFile -ErrorAction SilentlyContinue |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -and -not $_.StartsWith('#') } |
            ForEach-Object { [regex]::Escape($_) }
    )
}
$script:ExcludedRegex = if ($script:ExcludedPatterns -and $script:ExcludedPatterns.Count -gt 0) {
    ($script:ExcludedPatterns -join '|')
} else {
    $null
}

# Refresh PATH from registry
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$env:Path = ($machinePath, $userPath | Where-Object { $_ }) -join ';'

$logDir = Join-Path -Path $userDataDir -ChildPath 'logs'
$userToolLog = Join-Path -Path $logDir -ChildPath 'user-tools-pending.txt'
$chocoUserLog = Join-Path -Path $logDir -ChildPath 'choco-user-pending.json'

function Get-PipVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$PythonPath
    )

    $raw = (& $PythonPath -m pip --version 2>$null)
    if ($null -eq $raw) {
        return ''
    }

    $text = (@($raw) -join ' ').Trim()
    if ($text -match 'pip\s+([^\s]+)') {
        return $Matches[1]
    }
    return ''
}

function Get-WingetExitReason {
    [CmdletBinding()]
    param(
        [Nullable[int]]$ExitCode
    )

    if ($null -eq $ExitCode) {
        return 'Unknown reason (no exit code recorded)'
    }

    $code = [int]$ExitCode
    $unsigned = [BitConverter]::ToUInt32([BitConverter]::GetBytes($code), 0)
    $hex = '0x{0:X8}' -f $unsigned

    switch ($hex) {
        '0x00000000' { return 'Installer exited 0, but installed version did not change (app may require manual update or report a different version)' }
        '0x8A150010' { return "No applicable installer for this system ($hex)" }
        '0x8A150011' { return "Installer hash mismatch ($hex)" }
        '0x8A15002B' { return "No applicable upgrade found ($hex)" }
        '0x8A15003A' { return "Blocked by Group Policy ($hex)" }
        '0x8A15004F' { return "Available version is not newer than installed version ($hex)" }
        '0x8A150056' { return "Installer prohibits running as Administrator ($hex)" }
        '0x8A150061' { return "Another version is already installed ($hex)" }
        '0x8A150076' { return "Interactive authentication required ($hex)" }
        '0x8A15008E' { return "Different install technology - uninstall old version first, then install new version ($hex)" }
        '0x8A150101' { return "Application is currently running - close it and retry ($hex)" }
        '0x8A150102' { return "Another installation is already in progress ($hex)" }
        '0x8A150103' { return "One or more files are currently in use ($hex)" }
        '0x8A150107' { return "No network connectivity ($hex)" }
        '0x8A150109' { return "Reboot required to finish installation ($hex)" }
        '0x8A15010A' { return "Reboot required before installing ($hex)" }
        '0x8A15010D' { return "Another version is already installed ($hex)" }
        '0x8A150111' { return "Application is in use by another process ($hex)" }
        default {
            switch ($code) {
                1603 { return 'MSI fatal error during installation (1603)' }
                1618 { return 'Another MSI installation is already in progress (1618)' }
                1641 { return 'Reboot required to complete installation (1641)' }
                3010 { return 'Reboot required to complete installation (3010)' }
                default { return "WinGet/installer exited with code $code ($hex)" }
            }
        }
    }
}

function Resolve-ChocoPath {
    [CmdletBinding()]
    param(
        [switch]$RequireProtected
    )

    $chocoPath = $null
    $chocoBlocked = $null

    $chocoInfo = Resolve-SafeCommand -Name 'choco' -RequireProtected:$RequireProtected
    if ($chocoInfo.Path) {
        $chocoPath = $chocoInfo.Path
    } elseif ($chocoInfo.BlockedPath) {
        $chocoBlocked = $chocoInfo.BlockedPath
    }

    if (-not $chocoPath -and $env:ProgramData) {
        $stdChoco = Join-Path -Path $env:ProgramData -ChildPath 'chocolatey\bin\choco.exe'
        if (Test-Path -LiteralPath $stdChoco -PathType Leaf) {
            if (-not $RequireProtected -or (Test-IsProtectedPath -Path $stdChoco)) {
                $chocoPath = $stdChoco
            } else {
                $chocoBlocked = $stdChoco
            }
        }
    }

    if (-not $chocoPath -and -not $chocoBlocked -and $env:LOCALAPPDATA) {
        $userChoco = Join-Path -Path $env:LOCALAPPDATA -ChildPath 'UniGetUI\Chocolatey\bin\choco.exe'
        if (Test-Path -LiteralPath $userChoco -PathType Leaf) {
            if ($RequireProtected) {
                $chocoBlocked = $userChoco
            } else {
                $chocoPath = $userChoco
            }
        }
    }

    return [PSCustomObject]@{
        Path        = $chocoPath
        BlockedPath = $chocoBlocked
    }
}

function Invoke-ChocoUpdate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ChocoPath,
        [switch]$UserSpace
    )

    $lines = New-Object -TypeName System.Collections.Generic.List[object]
    $chocoOutdatedBefore = @(& $ChocoPath outdated -r 2>$null | Where-Object { $_ } | ForEach-Object {
        $parts = $_ -split '\|'
        if ($parts.Count -ge 4) {
            [PSCustomObject]@{
                Id        = $parts[0].Trim()
                Current   = $parts[1].Trim()
                Available = $parts[2].Trim()
                Pinned    = ($parts[3].Trim() -eq 'true')
            }
        }
    })

    $chocoExcept = @()
    $eligibleBefore = @()
    foreach ($pkg in $chocoOutdatedBefore) {
        if ($script:ExcludedRegex -and ($pkg.Id -match $script:ExcludedRegex)) {
            $chocoExcept += $pkg.Id
            if ($pkg.Id -match '^[A-Za-z0-9._-]+$') {
                & $ChocoPath pin add -n="$($pkg.Id)" 2>$null | Out-Null
            }
            $lines.Add([PSCustomObject]@{
                Message = "  [EXCLUDED] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)"
                Color   = 'Yellow'
            })
        } elseif ($pkg.Pinned) {
            $lines.Add([PSCustomObject]@{
                Message = "  [PINNED] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)"
                Color   = 'Yellow'
            })
        } else {
            $eligibleBefore += $pkg
        }
    }

    $modeSuffix = if ($UserSpace) { ' (user-space)' } else { '' }
    if ($eligibleBefore.Count -eq 0) {
        $lines.Add([PSCustomObject]@{
            Message = '  All Chocolatey packages are already up to date.'
            Color   = 'Gray'
        })
        $exclText = if ($chocoExcept.Count -gt 0) { " (excluded: $($chocoExcept.Count))" } else { '' }
        return [PSCustomObject]@{
            Status = 'OK'
            Notes  = "Already up to date$modeSuffix$exclText"
            Lines  = $lines.ToArray()
        }
    }

    foreach ($pkg in $eligibleBefore) {
        $lines.Add([PSCustomObject]@{
            Message = "  [PENDING] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)"
            Color   = 'White'
        })
    }

    if ($chocoExcept.Count -gt 0) {
        $exceptArg = "--except=$($chocoExcept -join ',')"
        $lines.Add([PSCustomObject]@{
            Message = "Excluding Chocolatey packages: $($chocoExcept -join ', ')"
            Color   = 'Yellow'
        })
        & $ChocoPath upgrade all -y $exceptArg
    } else {
        & $ChocoPath upgrade all -y
    }
    $chocoExit = $LASTEXITCODE

    $chocoOutdatedAfter = @(& $ChocoPath outdated -r 2>$null | Where-Object { $_ } | ForEach-Object {
        $parts = $_ -split '\|'
        if ($parts.Count -ge 4) { $parts[0].Trim().ToLowerInvariant() }
    })

    $chocoUpdated = 0
    $chocoNotUpdated = 0
    foreach ($pkg in $eligibleBefore) {
        if ($chocoOutdatedAfter -notcontains $pkg.Id.ToLowerInvariant()) {
            $chocoUpdated++
            $lines.Add([PSCustomObject]@{
                Message = "  [UPDATED] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)"
                Color   = 'Green'
            })
        } else {
            $chocoNotUpdated++
            $reason = if ($UserSpace) {
                'May require Administrator privileges (system-wide Chocolatey in C:\ProgramData\chocolatey is needed for elevated installs)'
            } else {
                "Upgrade failed (choco exit code: $chocoExit)"
            }
            $lines.Add([PSCustomObject]@{
                Message = "  [NOT UPDATED] $($pkg.Id): $($pkg.Current) (Available: $($pkg.Available)) - Reason: $reason"
                Color   = 'Yellow'
            })
        }
    }

    $status = if ($chocoNotUpdated -gt 0 -or $chocoExit -ne 0) { 'Warning' } else { 'OK' }
    $notes = if ($chocoNotUpdated -gt 0) {
        "Updated $chocoUpdated/$($eligibleBefore.Count), not updated: $chocoNotUpdated$modeSuffix (exit code: $chocoExit)"
    } else {
        "Updated $chocoUpdated/$($eligibleBefore.Count)$modeSuffix (exit code: $chocoExit)"
    }

    return [PSCustomObject]@{
        Status = $status
        Notes  = $notes
        Lines  = $lines.ToArray()
    }
}

# Run user-context tools BEFORE elevating so user-writable binaries never run as Admin
if (-not (Test-IsAdmin) -and -not $NoElevate -and -not $ElevatedChild) {
    $utLines = New-Object -TypeName System.Collections.Generic.List[string]

    $scoopInfo = Resolve-SafeCommand -Name 'scoop'
    if ($scoopInfo.Path) {
        Write-Host "`n[User-Space] Updating Scoop packages..." -ForegroundColor Cyan
        try {
            & $scoopInfo.Path update
            & $scoopInfo.Path update *
            $utLines.Add('Scoop: updated')
        } catch {
            Write-Host "Scoop warning: $($_.Exception.Message)" -ForegroundColor Yellow
            $utLines.Add("Scoop warning: $($_.Exception.Message)")
        }
    }

    $chocoUserInfo = Resolve-ChocoPath
    if ($chocoUserInfo.Path -and -not (Test-IsProtectedPath -Path $chocoUserInfo.Path)) {
        Write-Host "`n[User-Space] Updating user-installed Chocolatey packages..." -ForegroundColor Cyan
        try {
            $chocoUserResult = Invoke-ChocoUpdate -ChocoPath $chocoUserInfo.Path -UserSpace
        } catch {
            $chocoUserResult = [PSCustomObject]@{
                Status = 'Failed'
                Notes  = $_.Exception.Message
                Lines  = @([PSCustomObject]@{
                    Message = "  Chocolatey (user-space) warning: $($_.Exception.Message)"
                    Color   = 'Yellow'
                })
            }
        }
        foreach ($entry in @($chocoUserResult.Lines)) {
            if ($entry -and $entry.Message) {
                $entryColor = if ($entry.Color) { [string]$entry.Color } else { 'Gray' }
                Write-Host ([string]$entry.Message) -ForegroundColor $entryColor
            }
        }
        if (-not (Test-Path -LiteralPath $logDir)) {
            New-Item -ItemType Directory -Path $logDir -Force | Out-Null
        }
        $chocoUserResult | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $chocoUserLog -Encoding UTF8 -ErrorAction SilentlyContinue
    }

    $pyUserInfo = Resolve-SafeCommand -Name 'python'
    if ($pyUserInfo.Path -and -not (Test-IsProtectedPath -Path $pyUserInfo.Path)) {
        Write-Host "`n[User-Space] Updating user-installed pip..." -ForegroundColor Cyan
        try {
            $pipBefore = Get-PipVersion -PythonPath $pyUserInfo.Path
            if ($pipBefore) {
                & $pyUserInfo.Path -m pip install --upgrade pip --quiet 2>$null
                $pipAfter = Get-PipVersion -PythonPath $pyUserInfo.Path
                if ($pipAfter -and $pipBefore -ne $pipAfter) {
                    $utLines.Add("pip (user): $pipBefore -> $pipAfter")
                } elseif ($pipAfter) {
                    $utLines.Add("pip (user): up to date ($pipAfter)")
                } else {
                    $utLines.Add("pip (user): checked ($pipBefore)")
                }
            } else {
                $utLines.Add('pip (user): skipped (pip unavailable)')
            }
        } catch {
            $utLines.Add("pip (user) warning: $($_.Exception.Message)")
        }
    }

    $npmUserInfo = Resolve-SafeCommand -Name 'npm'
    if ($npmUserInfo.Path -and -not (Test-IsProtectedPath -Path $npmUserInfo.Path)) {
        Write-Host "`n[User-Space] Updating user-installed global npm packages..." -ForegroundColor Cyan
        try {
            $npmOutdatedBefore = @(& $npmUserInfo.Path outdated -g --parseable 2>$null)
            if ($npmOutdatedBefore.Count -eq 0) {
                $utLines.Add('npm (user): up to date')
            } else {
                & $npmUserInfo.Path update -g 2>$null
                $npmOutdatedAfter = @(& $npmUserInfo.Path outdated -g --parseable 2>$null)
                $npmDiff = $npmOutdatedBefore.Count - $npmOutdatedAfter.Count
                $utLines.Add("npm (user): $npmDiff/$($npmOutdatedBefore.Count) updated")
            }
        } catch {
            $utLines.Add("npm (user) warning: $($_.Exception.Message)")
        }
    }

    $codeInfo = Resolve-SafeCommand -Name 'code'
    if ($codeInfo.Path) {
        Write-Host "`n[User-Space] Updating VS Code extensions..." -ForegroundColor Cyan
        try {
            $extBefore = @{}
            foreach ($line in (& $codeInfo.Path --list-extensions --show-versions 2>$null)) {
                if ([string]$line -match '^([^@]+)@(.+)$') { $extBefore[$Matches[1]] = $Matches[2] }
            }
            & $codeInfo.Path --update-extensions
            $extAfter = @{}
            foreach ($line in (& $codeInfo.Path --list-extensions --show-versions 2>$null)) {
                if ([string]$line -match '^([^@]+)@(.+)$') { $extAfter[$Matches[1]] = $Matches[2] }
            }
            $updatedExt = @()
            foreach ($k in $extAfter.Keys) {
                if ($extBefore.ContainsKey($k) -and $extBefore[$k] -ne $extAfter[$k]) {
                    $updatedExt += "  [UPDATED] VS Code ext $k`: $($extBefore[$k]) -> $($extAfter[$k])"
                }
            }
            if ($updatedExt.Count -gt 0) {
                $utLines.Add("VS Code extensions: updated $($updatedExt.Count) of $($extAfter.Count)")
                foreach ($line in $updatedExt) { $utLines.Add($line) }
            } else {
                $utLines.Add("VS Code extensions: Already up to date ($($extAfter.Count) installed)")
            }
        } catch {
            $utLines.Add("VS Code extensions warning: $($_.Exception.Message)")
        }
    }

    if ($utLines.Count -gt 0) {
        if (-not (Test-Path -LiteralPath $logDir)) {
            New-Item -ItemType Directory -Path $logDir -Force | Out-Null
        }
        $utLines | Set-Content -LiteralPath $userToolLog -Encoding UTF8 -ErrorAction SilentlyContinue
        foreach ($ul in $utLines) { Write-Host $ul -ForegroundColor Gray }
    }

    $systemPowerShell = Resolve-SafeSystemTool -RelativePath 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if (-not $systemPowerShell) {
        Write-Host 'Unable to locate System32 Windows PowerShell binary for elevation.' -ForegroundColor Red
        exit 1
    }

    Write-Host "`nElevating once to Administrator to avoid repeated UAC prompts..." -ForegroundColor Yellow
    $hasMotw = $null -ne (Get-Item -LiteralPath $PSCommandPath -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue)
    $execPolicy = if ($hasMotw) { 'Bypass' } else { 'RemoteSigned' }
    $argList = @(
        '-NoProfile',
        '-ExecutionPolicy', $execPolicy,
        '-File', "`"$PSCommandPath`"",
        '-ElevatedChild',
        '-SkipUserTools'
    )
    if ($SkipWindowsUpdate) { $argList += '-SkipWindowsUpdate' }
    if ($IncludeUnknown)    { $argList += '-IncludeUnknown' }
    if ($NoPause)           { $argList += '-NoPause' }

    try {
        $proc = Start-Process -FilePath $systemPowerShell -Verb RunAs -ArgumentList $argList -Wait -PassThru
        exit $proc.ExitCode
    } catch {
        Write-Host "Elevation cancelled or failed: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

# Setup logging directory (avoid Start-Transcript so native WinGet/Choco progress bars render properly)
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logFile = Join-Path -Path $logDir -ChildPath "quietpatch-$timestamp.log"
$wingetLogFile = Join-Path -Path $logDir -ChildPath "winget-$timestamp.log"

Get-ChildItem -LiteralPath $logDir -Filter '*.log' |
    Sort-Object -Property LastWriteTime -Descending |
    Select-Object -Skip 40 |
    Remove-Item -Force -ErrorAction SilentlyContinue

function Write-QuietPatchLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Message,
        [string]$Color = 'White'
    )
    Write-Host $Message -ForegroundColor $Color
    $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message
    Add-Content -LiteralPath $logFile -Value $line -ErrorAction SilentlyContinue
}

function Get-RunningGuiApp {
    [CmdletBinding()]
    param()

    $ignoredNames = @(
        'explorer', 'powershell', 'pwsh', 'cmd', 'conhost', 'WindowsTerminal',
        'ApplicationFrameHost', 'SystemSettings', 'TextInputHost', 'SearchHost',
        'StartMenuExperienceHost', 'ShellExperienceHost', 'LockApp', 'msedgewebview2',
        'UniGetUI', 'uniget', 'winget', 'choco', 'Taskmgr', 'msiexec', 'svchost'
    )

    $apps = @{}
    $procs = Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $_.MainWindowHandle -ne [IntPtr]::Zero -and
        $ignoredNames -notcontains $_.ProcessName
    }

    foreach ($p in $procs) {
        $exePath = $null
        try { $exePath = $p.Path } catch { $null = $_ }
        if (-not $exePath) { continue }
        $key = $exePath.ToLowerInvariant()
        if (-not $apps.ContainsKey($key)) {
            $apps[$key] = [PSCustomObject]@{
                Name = $p.ProcessName
                Path = $exePath
            }
        }
    }
    return $apps.Values
}

function Restore-ClosedApp {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [array]$BeforeApps
    )

    if (-not $BeforeApps -or $BeforeApps.Count -eq 0) { return @() }

    $explorerPath = Resolve-SafeSystemTool -RelativePath 'explorer.exe'
    if (-not $explorerPath) {
        Write-QuietPatchLog -Message 'Could not locate Windows explorer.exe to reopen closed apps.' -Color 'Yellow'
        return @()
    }

    $reopened = @()
    $startApps = $null
    $appxPkgs = $null

    foreach ($app in $BeforeApps) {
        $stillRunning = Get-Process -Name $app.Name -ErrorAction SilentlyContinue
        if ($stillRunning) { continue }

        if (-not $PSCmdlet.ShouldProcess($app.Name, 'Reopen closed application')) {
            continue
        }

        try {
            if ($app.Path -like "$script:NativeProgramFiles\WindowsApps\*" -or ($env:ProgramFiles -and $app.Path -like "$env:ProgramFiles\WindowsApps\*")) {
                if (-not $startApps) { $startApps = Get-StartApps -ErrorAction SilentlyContinue }
                if (-not $appxPkgs) { $appxPkgs = Get-AppxPackage -ErrorAction SilentlyContinue }

                $pkg = $appxPkgs | Where-Object { $_.InstallLocation -and $app.Path.StartsWith($_.InstallLocation, [StringComparison]::OrdinalIgnoreCase) } | Select-Object -First 1
                $match = $null
                if ($pkg) {
                    $match = $startApps | Where-Object { $_.AppID -like "$($pkg.PackageFamilyName)!*" } | Select-Object -First 1
                }
                if (-not $match) {
                    $match = $startApps | Where-Object { $_.Name -like "*$($app.Name)*" } | Select-Object -First 1
                }
                if ($match) {
                    # Launch via explorer.exe so it starts non-elevated as the desktop user
                    Start-Process -FilePath $explorerPath -ArgumentList "shell:AppsFolder\$($match.AppID)"
                    $reopened += $app.Name
                }
            } elseif (Test-Path -LiteralPath $app.Path -PathType Leaf) {
                # Launch via explorer.exe so GUI apps open in normal user context
                Start-Process -FilePath $explorerPath -ArgumentList "`"$($app.Path)`""
                $reopened += $app.Name
            }
        } catch {
            Write-QuietPatchLog -Message "Could not reopen $($app.Name): $($_.Exception.Message)" -Color 'Yellow'
        }
    }
    return $reopened
}

function Get-WingetUpgradeItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$WingetPath,
        [switch]$IncludeUnknownFlag,
        [string]$Source
    )

    $wingetArgs = @('upgrade', '--accept-source-agreements', '--disable-interactivity')
    if ($IncludeUnknownFlag) { $wingetArgs += '--include-unknown' }
    if ($Source) { $wingetArgs += @('--source', $Source) }

    $lines = & $WingetPath @wingetArgs 2>$null
    $items = @()

    $headerIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'Name\s+Id\s+Version\s+Available') {
            $headerIdx = $i
            break
        }
    }
    if ($headerIdx -lt 0) { return $items }

    $header = $lines[$headerIdx]
    $idStart = $header.IndexOf('Id')
    $verStart = $header.IndexOf('Version')
    $availStart = $header.IndexOf('Available')
    $srcStart = $header.IndexOf('Source')
    if ($idStart -lt 0 -or $verStart -le $idStart) { return $items }

    for ($i = $headerIdx + 2; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ([string]::IsNullOrWhiteSpace($line)) { break }
        if ($line -match '^\d+\s+upgrades?\s+available' -or $line -match 'upgrades?\s+have\s+pins') { break }
        if ($line.Length -le $idStart) { continue }

        $name = $line.Substring(0, [Math]::Min($idStart, $line.Length)).Trim()
        $idLen = [Math]::Min($verStart - $idStart, $line.Length - $idStart)
        if ($idLen -le 0) { continue }
        $id = $line.Substring($idStart, $idLen).Trim()

        $version = ''
        if ($line.Length -gt $verStart) {
            if ($availStart -gt $verStart) {
                $verLen = [Math]::Min($availStart - $verStart, $line.Length - $verStart)
                $version = $line.Substring($verStart, $verLen).Trim()
            } else {
                $version = $line.Substring($verStart).Trim()
            }
        }

        $available = ''
        if ($availStart -ge 0 -and $line.Length -gt $availStart) {
            if ($srcStart -gt $availStart) {
                $availLen = [Math]::Min($srcStart - $availStart, $line.Length - $availStart)
                $available = $line.Substring($availStart, $availLen).Trim()
            } else {
                $available = $line.Substring($availStart).Trim()
            }
        }

        $sourceName = ''
        if ($srcStart -ge 0 -and $line.Length -gt $srcStart) {
            $sourceName = $line.Substring($srcStart).Trim()
        }

        if ($id -and ($id -notmatch '^-')) {
            $isExcluded = $false
            if ($script:ExcludedRegex) {
                $isExcluded = ($name -match $script:ExcludedRegex -or $id -match $script:ExcludedRegex)
            }
            $items += [PSCustomObject]@{
                Name      = $name
                Id        = $id
                Version   = $version
                Available = $available
                Source    = $sourceName
                Excluded  = $isExcluded
            }
        }
    }
    return $items
}

$results = New-Object -TypeName System.Collections.Generic.List[object]
$overallStopwatch = [Diagnostics.Stopwatch]::StartNew()
$rebootRequired = $false
$isAdmin = Test-IsAdmin

$totalSteps = 8
$currentStep = 0

function Write-SafeProgress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [int]$Id,
        [int]$ParentId = -1,
        [Parameter(Mandatory)]
        [string]$Activity,
        [string]$Status = ' ',
        [int]$PercentComplete = 0,
        [switch]$Completed
    )
    try {
        $p = @{ Id = $Id; Activity = $Activity }
        if ($ParentId -ge 0) { $p.ParentId = $ParentId }
        if ($Completed) {
            $p.Completed = $true
        } else {
            $p.Status = $Status
            $p.PercentComplete = $PercentComplete
        }
        Write-Progress @p
    } catch {
        $null = $_ # Ignore progress host errors in non-interactive sessions
    }
}

function Write-StepHeader {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )
    $script:currentStep++
    $pct = [int](($script:currentStep - 1) / $script:totalSteps * 100)
    Write-SafeProgress -Id 1 -Activity "QuietPatch v$script:QuietPatchVersion - System & Security Update" -Status "Step $script:currentStep of $script:totalSteps`: $Name" -PercentComplete $pct
    Write-QuietPatchLog -Message "`n============================================================" -Color 'DarkGray'
    Write-QuietPatchLog -Message ">>> [$script:currentStep/$script:totalSteps] $Name" -Color 'Cyan'
    Write-QuietPatchLog -Message '============================================================' -Color 'DarkGray'
}

function Add-StepResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,
        [Parameter(Mandatory)]
        [string]$Status,
        [Parameter(Mandatory)]
        [Diagnostics.Stopwatch]$Stopwatch,
        [Parameter(Mandatory)]
        [string]$Notes
    )
    $Stopwatch.Stop()
    $results.Add([PSCustomObject]@{
        Step     = $Name
        Status   = $Status
        Duration = '{0:N1}s' -f $Stopwatch.Elapsed.TotalSeconds
        Notes    = if ($Notes.Length -gt 80) { $Notes.Substring(0, 77) + '...' } else { $Notes }
    })
    Write-QuietPatchLog -Message "[$Name] $Status - $Notes" -Color 'Gray'
}

Write-QuietPatchLog -Message "=== QuietPatch v$script:QuietPatchVersion ===" -Color 'Cyan'

# Snapshot running GUI apps before any updates run
$runningAppsBefore = Get-RunningGuiApp
if ($runningAppsBefore.Count -gt 0) {
    $appNames = ($runningAppsBefore | ForEach-Object { $_.Name }) -join ', '
    Write-QuietPatchLog -Message ("Tracking {0} open app(s) to reopen if closed during updates: {1}" -f $runningAppsBefore.Count, $appNames) -Color 'DarkCyan'
}

# 1. Microsoft Defender Signatures
$stepName = 'Microsoft Defender Signatures'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    if (Get-Command -Name 'Update-MpSignature' -ErrorAction SilentlyContinue) {
        $beforeSig = $null
        $afterSig = $null
        try { $beforeSig = (Get-MpComputerStatus -ErrorAction SilentlyContinue).AntivirusSignatureVersion } catch { $null = $_ }
        Update-MpSignature -ErrorAction Stop
        try { $afterSig = (Get-MpComputerStatus -ErrorAction SilentlyContinue).AntivirusSignatureVersion } catch { $null = $_ }

        if ($beforeSig -and $afterSig -and $beforeSig -ne $afterSig) {
            Write-QuietPatchLog -Message "  [UPDATED] Defender Signatures: $beforeSig -> $afterSig" -Color 'Green'
            Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Updated: $beforeSig -> $afterSig"
        } elseif ($afterSig) {
            Write-QuietPatchLog -Message "  Already up to date (Signature version: $afterSig)" -Color 'Gray'
            Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Already up to date ($afterSig)"
        } else {
            Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes 'Signatures checked/updated'
        }
    } else {
        Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'Defender cmdlet unavailable'
    }
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

# 2. WinGet Apps (winget + msstore) with exclusions & detailed before/after diff
$stepName = 'WinGet & Store Apps'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $wingetPath = Resolve-SafeWinget
    if (-not $wingetPath) {
        Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'Verified winget binary not found'
    } else {
        Write-QuietPatchLog -Message 'Refreshing WinGet sources...' -Color 'Gray'
        & $wingetPath source update --disable-interactivity

        Write-QuietPatchLog -Message 'Checking pending upgrades & applying exclusions...' -Color 'Gray'
        $upgradeItems = @(Get-WingetUpgradeItem -WingetPath $wingetPath -IncludeUnknownFlag:$IncludeUnknown)
        $excludedBefore = @($upgradeItems | Where-Object { $_.Excluded })
        $allowedBefore = @($upgradeItems | Where-Object { -not $_.Excluded })

        $excludedCount = $excludedBefore.Count
        $firstPassIds = @()
        foreach ($item in $excludedBefore) {
            $firstPassIds += $item.Id.ToLowerInvariant()
            Write-QuietPatchLog -Message "  [EXCLUDED] $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" -Color 'Yellow'
            & $wingetPath pin add --id $item.Id --blocking --accept-source-agreements --disable-interactivity 2>$null | Out-Null
        }

        $updatedCount = 0
        $notUpdatedCount = 0
        $pkgExitCodes = @{}
        $ellipsisChar = [char]0x2026

        if ($allowedBefore.Count -eq 0) {
            Write-QuietPatchLog -Message '  All WinGet apps are already up to date.' -Color 'Gray'
        } else {
            Write-QuietPatchLog -Message "Found $($allowedBefore.Count) pending WinGet upgrade(s):" -Color 'White'
            foreach ($item in $allowedBefore) {
                $firstPassIds += $item.Id.ToLowerInvariant()
                Write-QuietPatchLog -Message "  [PENDING] $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" -Color 'White'
            }

            foreach ($item in $allowedBefore) {
                $key = $item.Id.ToLowerInvariant()
                $isTruncatedId = $item.Id.EndsWith($ellipsisChar)
                $targetId = if ($isTruncatedId) { $item.Id.TrimEnd($ellipsisChar) } else { $item.Id }

                Write-QuietPatchLog -Message "  Upgrading $($item.Name) [$($item.Id)] ($($item.Version) -> $($item.Available))..." -Color 'Gray'
                $wgPkgArgs = @('upgrade', '--id', $targetId)
                if (-not $isTruncatedId) {
                    $wgPkgArgs += '--exact'
                }
                if ($item.Source) {
                    $wgPkgArgs += @('--source', $item.Source)
                }
                $wgPkgArgs += @(
                    '--silent',
                    '--accept-package-agreements',
                    '--accept-source-agreements',
                    '--disable-interactivity',
                    '--log', $wingetLogFile
                )
                if ($IncludeUnknown) {
                    $wgPkgArgs += '--include-unknown'
                }
                & $wingetPath @wgPkgArgs
                $pkgExitCodes[$key] = $LASTEXITCODE
            }

            $afterItems = @(Get-WingetUpgradeItem -WingetPath $wingetPath -IncludeUnknownFlag:$IncludeUnknown)
            $afterIds = @{}
            foreach ($ai in $afterItems) { $afterIds[$ai.Id.ToLowerInvariant()] = $ai }

            foreach ($item in $allowedBefore) {
                $key = $item.Id.ToLowerInvariant()
                if (-not $afterIds.ContainsKey($key)) {
                    $updatedCount++
                    Write-QuietPatchLog -Message "  [UPDATED] $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" -Color 'Green'
                } else {
                    $notUpdatedCount++
                    $reason = Get-WingetExitReason -ExitCode $pkgExitCodes[$key]
                    Write-QuietPatchLog -Message "  [NOT UPDATED] $($item.Name) [$($item.Id)]: $($item.Version) (Available: $($item.Available)) - Reason: $reason" -Color 'Yellow'
                }
            }
        }

        # Explicitly run msstore source pass too (with same exclusion protection, skipping items already processed)
        $msItems = @(Get-WingetUpgradeItem -WingetPath $wingetPath -Source 'msstore' | Where-Object {
            $firstPassIds -notcontains $_.Id.ToLowerInvariant()
        })
        $msExcluded = @($msItems | Where-Object { $_.Excluded })
        foreach ($item in $msExcluded) {
            Write-QuietPatchLog -Message "  [EXCLUDED] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" -Color 'Yellow'
            & $wingetPath pin add --id $item.Id --blocking --accept-source-agreements --disable-interactivity 2>$null | Out-Null
        }
        $msAllowed = @($msItems | Where-Object { -not $_.Excluded })
        $msUpdatedCount = 0
        $msNotUpdatedCount = 0
        $msPkgExitCodes = @{}
        if ($msAllowed.Count -eq 0) {
            Write-QuietPatchLog -Message '  Microsoft Store (winget msstore): already up to date.' -Color 'Gray'
        } else {
            Write-QuietPatchLog -Message "Updating $($msAllowed.Count) Microsoft Store package(s) via winget msstore..." -Color 'Gray'
            foreach ($item in $msAllowed) {
                Write-QuietPatchLog -Message "  [PENDING] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" -Color 'White'
            }
            foreach ($item in $msAllowed) {
                $key = $item.Id.ToLowerInvariant()
                $isTruncatedId = $item.Id.EndsWith($ellipsisChar)
                $targetId = if ($isTruncatedId) { $item.Id.TrimEnd($ellipsisChar) } else { $item.Id }

                Write-QuietPatchLog -Message "  Upgrading (msstore) $($item.Name) [$($item.Id)] ($($item.Version) -> $($item.Available))..." -Color 'Gray'
                $msPkgArgs = @('upgrade', '--id', $targetId)
                if (-not $isTruncatedId) {
                    $msPkgArgs += '--exact'
                }
                $msPkgArgs += @(
                    '--source', 'msstore',
                    '--silent',
                    '--accept-package-agreements',
                    '--accept-source-agreements',
                    '--disable-interactivity',
                    '--log', $wingetLogFile
                )
                & $wingetPath @msPkgArgs
                $msPkgExitCodes[$key] = $LASTEXITCODE
            }
            $msAfter = @(Get-WingetUpgradeItem -WingetPath $wingetPath -Source 'msstore')
            $msAfterIds = @{}
            foreach ($ai in $msAfter) { $msAfterIds[$ai.Id.ToLowerInvariant()] = $ai }
            foreach ($item in $msAllowed) {
                $key = $item.Id.ToLowerInvariant()
                if (-not $msAfterIds.ContainsKey($key)) {
                    $msUpdatedCount++
                    Write-QuietPatchLog -Message "  [UPDATED] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" -Color 'Green'
                } else {
                    $msNotUpdatedCount++
                    $reason = Get-WingetExitReason -ExitCode $msPkgExitCodes[$key]
                    Write-QuietPatchLog -Message "  [NOT UPDATED] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) (Available: $($item.Available)) - Reason: $reason" -Color 'Yellow'
                }
            }
        }

        $totalUpdated = $updatedCount + $msUpdatedCount
        $totalNotUpdated = $notUpdatedCount + $msNotUpdatedCount
        $totalPending = $allowedBefore.Count + $msAllowed.Count
        if ($totalPending -eq 0) {
            Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Already up to date (excluded: $excludedCount)"
        } elseif ($totalNotUpdated -eq 0) {
            Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Updated $totalUpdated/$totalPending (excluded: $excludedCount)"
        } else {
            Add-StepResult -Name $stepName -Status 'Warning' -Stopwatch $sw -Notes "Updated $totalUpdated/$totalPending, not updated: $totalNotUpdated (excluded: $excludedCount)"
        }
    }
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

# 3. Microsoft Store Native App Update Trigger
$stepName = 'Microsoft Store Background Update'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $mdmObj = Get-CimInstance -Namespace 'root\cimv2\mdm\dmmap' -ClassName 'MDM_EnterpriseModernAppManagement_AppManagement01' -ErrorAction SilentlyContinue
    if ($mdmObj) {
        $res = Invoke-CimMethod -InputObject $mdmObj -MethodName 'UpdateScanMethod' -ErrorAction SilentlyContinue
        Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Background Store scan triggered (ReturnValue: $($res.ReturnValue))"
    } else {
        Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'MDM Store class unavailable'
    }
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

# 4. Chocolatey Packages (admin-protected choco.exe only when elevated; user-space ran pre-elevation)
$stepName = 'Chocolatey Packages'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $userChocoHandled = $false
    $userChocoStatus = 'OK'
    $userChocoNotes = ''
    $validConsoleColors = [Enum]::GetNames([ConsoleColor])

    if (Test-Path -LiteralPath $chocoUserLog -PathType Leaf) {
        $chocoUserData = $null
        try {
            $rawChocoJson = Get-Content -LiteralPath $chocoUserLog -Raw -ErrorAction Stop
            if ($rawChocoJson) {
                $chocoUserData = $rawChocoJson | ConvertFrom-Json -ErrorAction Stop
            }
        } catch {
            Write-QuietPatchLog -Message "  Could not read user-space Chocolatey log: $($_.Exception.Message)" -Color 'Yellow'
        }
        Remove-Item -LiteralPath $chocoUserLog -Force -ErrorAction SilentlyContinue

        if ($chocoUserData) {
            $userChocoHandled = $true
            $allowedStatuses = @('OK', 'Warning', 'Skipped', 'Failed')
            $parsedStatus = [string]$chocoUserData.Status
            $userChocoStatus = if ($allowedStatuses -contains $parsedStatus) { $parsedStatus } else { 'OK' }
            $userChocoNotes = [string]$chocoUserData.Notes

            foreach ($entry in @($chocoUserData.Lines)) {
                if ($entry -and -not [string]::IsNullOrEmpty([string]$entry.Message)) {
                    $entryColor = if ($entry.Color -and ($validConsoleColors -contains [string]$entry.Color)) {
                        [string]$entry.Color
                    } else {
                        'Gray'
                    }
                    Write-QuietPatchLog -Message ([string]$entry.Message) -Color $entryColor
                }
            }
        }
    }

    $chocoInfo = Resolve-ChocoPath -RequireProtected:$isAdmin
    if ($chocoInfo.Path) {
        $chocoResult = Invoke-ChocoUpdate -ChocoPath $chocoInfo.Path -UserSpace:(-not $isAdmin)
        foreach ($entry in @($chocoResult.Lines)) {
            if ($entry -and -not [string]::IsNullOrEmpty([string]$entry.Message)) {
                $entryColor = if ($entry.Color -and ($validConsoleColors -contains [string]$entry.Color)) {
                    [string]$entry.Color
                } else {
                    'Gray'
                }
                Write-QuietPatchLog -Message ([string]$entry.Message) -Color $entryColor
            }
        }

        if ($userChocoHandled) {
            $statusRank = @{ 'OK' = 0; 'Skipped' = 0; 'Warning' = 1; 'Failed' = 2 }
            $finalStatus = if ($statusRank[$chocoResult.Status] -ge $statusRank[$userChocoStatus]) {
                $chocoResult.Status
            } else {
                $userChocoStatus
            }
            $combinedNotes = (@($userChocoNotes, $chocoResult.Notes) | Where-Object { $_ }) -join '; '
            Add-StepResult -Name $stepName -Status $finalStatus -Stopwatch $sw -Notes $combinedNotes
        } else {
            Add-StepResult -Name $stepName -Status $chocoResult.Status -Stopwatch $sw -Notes $chocoResult.Notes
        }
    } elseif ($userChocoHandled) {
        Add-StepResult -Name $stepName -Status $userChocoStatus -Stopwatch $sw -Notes $userChocoNotes
    } elseif ($chocoInfo.BlockedPath) {
        Write-QuietPatchLog -Message "  [SKIPPED - Security] Chocolatey at '$($chocoInfo.BlockedPath)' is writable by non-admin users and will not be executed as Administrator. Run 'qpatch' from a normal (non-admin) terminal so user-space Chocolatey runs before elevation, or install system-wide Chocolatey in C:\ProgramData\chocolatey." -Color 'Yellow'
        Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'Blocked user-writable choco.exe while elevated'
    } else {
        Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'choco not installed'
    }
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

# 5. WSL2 Kernel (resolved from System32 or Program Files only)
$stepName = 'WSL2 Kernel'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $wslPath = Resolve-SafeSystemTool -RelativePath 'System32\wsl.exe'
    if (-not $wslPath -and $script:NativeProgramFiles) {
        $pfWsl = Join-Path -Path $script:NativeProgramFiles -ChildPath 'WSL\wsl.exe'
        if (Test-Path -LiteralPath $pfWsl -PathType Leaf) {
            $wslPath = $pfWsl
        }
    }

    if (-not $wslPath) {
        Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'wsl not found'
    } else {
        $null = & $wslPath --status 2>$null
        if ($LASTEXITCODE -ne 0) {
            Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'WSL not enabled'
        } else {
            $getWslVer = {
                $vLines = & $wslPath --version 2>$null | Where-Object { $_ -match 'WSL|Kernel' }
                if ($vLines) { ($vLines | ForEach-Object { ($_ -replace '\s+', ' ').Trim() }) -join '; ' } else { '' }
            }
            $wslBefore = & $getWslVer
            & $wslPath --update
            $wslAfter = & $getWslVer

            if ($wslBefore -and $wslAfter -and $wslBefore -ne $wslAfter) {
                Write-QuietPatchLog -Message "  [UPDATED] WSL: $wslBefore -> $wslAfter" -Color 'Green'
                Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Updated: $wslAfter"
            } elseif ($wslAfter) {
                Write-QuietPatchLog -Message "  Already up to date ($wslAfter)" -Color 'Gray'
                Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Already up to date ($wslAfter)"
            } else {
                Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes 'WSL checked/updated'
            }
        }
    }
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

# 6. Developer Tools (pip / npm / dotnet / vscode; protected paths only when elevated)
$stepName = 'Developer Tools'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $notes = @()
    $userHandledText = ''

    # Include user-space tool log collected before elevation (if any)
    if (Test-Path -LiteralPath $userToolLog -PathType Leaf) {
        $utLines = @(Get-Content -LiteralPath $userToolLog -ErrorAction SilentlyContinue)
        $userHandledText = $utLines -join "`n"
        foreach ($ul in $utLines) { Write-QuietPatchLog -Message $ul -Color 'Gray' }
        $utSummary = @($utLines | Where-Object { $_ -notmatch '^\s+\[UPDATED\]' })
        if ($utSummary.Count -gt 0) { $notes += ($utSummary -join ', ') }
        Remove-Item -LiteralPath $userToolLog -Force -ErrorAction SilentlyContinue
    }

    # Python pip
    $pyInfo = Resolve-SafeCommand -Name 'python' -RequireProtected:$isAdmin
    if ($pyInfo.Path) {
        $pipBefore = Get-PipVersion -PythonPath $pyInfo.Path
        if ($pipBefore) {
            & $pyInfo.Path -m pip install --upgrade pip --quiet 2>$null
            $pipAfter = Get-PipVersion -PythonPath $pyInfo.Path
            if ($pipAfter -and $pipBefore -ne $pipAfter) {
                Write-QuietPatchLog -Message "  [UPDATED] pip: $pipBefore -> $pipAfter" -Color 'Green'
                $notes += "pip: $pipBefore -> $pipAfter"
            } elseif ($pipAfter) {
                Write-QuietPatchLog -Message "  pip: Already up to date ($pipAfter)" -Color 'Gray'
                $notes += "pip: up to date ($pipAfter)"
            } else {
                $notes += "pip checked ($pipBefore)"
            }
        } else {
            Write-QuietPatchLog -Message '  pip: skipped (pip unavailable)' -Color 'Gray'
            $notes += 'pip: skipped'
        }
    } elseif ($pyInfo.BlockedPath -and ($userHandledText -notmatch 'pip \(user\)')) {
        Write-QuietPatchLog -Message "  [SKIPPED - Security] python at '$($pyInfo.BlockedPath)' is in a user-writable path and will not be executed as Administrator." -Color 'Yellow'
    }

    # npm global packages
    $npmInfo = Resolve-SafeCommand -Name 'npm' -RequireProtected:$isAdmin
    if ($npmInfo.Path) {
        $npmOutdatedBefore = @(& $npmInfo.Path outdated -g --parseable 2>$null)
        if ($npmOutdatedBefore.Count -eq 0) {
            Write-QuietPatchLog -Message '  npm global packages: Already up to date' -Color 'Gray'
            $notes += 'npm: up to date'
        } else {
            & $npmInfo.Path update -g 2>$null
            $npmOutdatedAfter = @(& $npmInfo.Path outdated -g --parseable 2>$null)
            $npmDiff = $npmOutdatedBefore.Count - $npmOutdatedAfter.Count
            Write-QuietPatchLog -Message "  [UPDATED] npm global packages: $npmDiff/$($npmOutdatedBefore.Count) updated" -Color 'Green'
            $notes += "npm: $npmDiff/$($npmOutdatedBefore.Count) updated"
        }
    } elseif ($npmInfo.BlockedPath -and ($userHandledText -notmatch 'npm \(user\)')) {
        Write-QuietPatchLog -Message "  [SKIPPED - Security] npm at '$($npmInfo.BlockedPath)' is in a user-writable path and will not be executed as Administrator." -Color 'Yellow'
    }

    # .NET global tools
    $dotnetInfo = Resolve-SafeCommand -Name 'dotnet' -RequireProtected:$isAdmin
    if ($dotnetInfo.Path) {
        $sdks = & $dotnetInfo.Path --list-sdks 2>$null
        if ($sdks) {
            $dtOut = @(& $dotnetInfo.Path tool update --all --global 2>$null)
            $dtUpdated = @($dtOut | Where-Object { $_ -match 'was successfully updated' })
            if ($dtUpdated.Count -gt 0) {
                foreach ($dl in $dtUpdated) { Write-QuietPatchLog -Message "  [UPDATED] $dl" -Color 'Green' }
                $notes += "dotnet tools: $($dtUpdated.Count) updated"
            } else {
                Write-QuietPatchLog -Message '  dotnet global tools: Already up to date' -Color 'Gray'
                $notes += 'dotnet tools: up to date'
            }
        }
    } elseif ($dotnetInfo.BlockedPath) {
        Write-QuietPatchLog -Message "  [SKIPPED - Security] dotnet at '$($dotnetInfo.BlockedPath)' is in a user-writable path and will not be executed as Administrator." -Color 'Yellow'
    }

    # VS Code extensions (only if not already handled in user-space)
    if (-not $SkipUserTools) {
        $codeInfo = Resolve-SafeCommand -Name 'code' -RequireProtected:$isAdmin
        if ($codeInfo.Path) {
            $extBefore = @{}
            foreach ($line in (& $codeInfo.Path --list-extensions --show-versions 2>$null)) {
                if ([string]$line -match '^([^@]+)@(.+)$') { $extBefore[$Matches[1]] = $Matches[2] }
            }
            & $codeInfo.Path --update-extensions
            $extAfter = @{}
            foreach ($line in (& $codeInfo.Path --list-extensions --show-versions 2>$null)) {
                if ([string]$line -match '^([^@]+)@(.+)$') { $extAfter[$Matches[1]] = $Matches[2] }
            }
            $vsUpdated = 0
            foreach ($k in $extAfter.Keys) {
                if ($extBefore.ContainsKey($k) -and $extBefore[$k] -ne $extAfter[$k]) {
                    $vsUpdated++
                    Write-QuietPatchLog -Message "  [UPDATED] VS Code ext $k`: $($extBefore[$k]) -> $($extAfter[$k])" -Color 'Green'
                }
            }
            if ($vsUpdated -eq 0) {
                Write-QuietPatchLog -Message "  VS Code extensions: Already up to date ($($extAfter.Count) installed)" -Color 'Gray'
                $notes += "vscode: up to date ($($extAfter.Count))"
            } else {
                $notes += "vscode: $vsUpdated updated"
            }
        } elseif ($codeInfo.BlockedPath -and ($userHandledText -notmatch 'VS Code extensions')) {
            Write-QuietPatchLog -Message "  [SKIPPED - Security] code at '$($codeInfo.BlockedPath)' is in a user-writable path and will not be executed as Administrator." -Color 'Yellow'
        }
    }

    $msg = if ($notes.Count -eq 0) { 'None detected' } else { $notes -join ', ' }
    Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes $msg
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

# 7. Windows Security & OS Updates (Native WUA COM API with per-item progress)
$stepName = 'Windows Security & OS Updates'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
if (-not $SkipWindowsUpdate) {
    try {
        if (-not $isAdmin) {
            Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes 'Requires Administrator'
        } else {
            $session = New-Object -ComObject 'Microsoft.Update.Session'
            $searcher = $session.CreateUpdateSearcher()
            Write-QuietPatchLog -Message 'Searching for Windows updates...' -Color 'Gray'
            Write-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Status 'Searching for updates...' -PercentComplete 10
            $searchResult = $searcher.Search("IsInstalled=0 and Type='Software' and IsHidden=0")

            $count = $searchResult.Updates.Count
            if ($count -eq 0) {
                Write-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Completed
                Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes 'Windows is already up to date'
            } else {
                Write-QuietPatchLog -Message "Found $count Windows update(s):" -Color 'Yellow'
                $downloader = $session.CreateUpdateDownloader()
                $installer = $session.CreateUpdateInstaller()
                $installedCount = 0

                for ($i = 0; $i -lt $count; $i++) {
                    $u = $searchResult.Updates.Item($i)
                    $pct = [int](($i / $count) * 100)
                    Write-QuietPatchLog -Message ('  [{0}/{1}] {2}' -f ($i + 1), $count, $u.Title) -Color 'White'

                    if (-not $u.EulaAccepted) { $u.AcceptEula() }

                    $singleCol = New-Object -ComObject 'Microsoft.Update.UpdateColl'
                    $null = $singleCol.Add($u)

                    Write-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Status ('Downloading [{0}/{1}]: {2}' -f ($i + 1), $count, $u.Title) -PercentComplete $pct
                    $downloader.Updates = $singleCol
                    $null = $downloader.Download()

                    if ($u.IsDownloaded) {
                        Write-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Status ('Installing [{0}/{1}]: {2}' -f ($i + 1), $count, $u.Title) -PercentComplete $pct
                        $installer.Updates = $singleCol
                        $instRes = $installer.Install()
                        if ($instRes.RebootRequired) { $rebootRequired = $true }
                        if ($instRes.ResultCode -eq 2 -or $instRes.ResultCode -eq 3) {
                            $installedCount++
                            Write-QuietPatchLog -Message "  [UPDATED] $($u.Title)" -Color 'Green'
                        } else {
                            Write-QuietPatchLog -Message "  [FAILED] $($u.Title) (ResultCode: $($instRes.ResultCode))" -Color 'Red'
                        }
                    } else {
                        Write-QuietPatchLog -Message "  [FAILED] $($u.Title) (download failed)" -Color 'Red'
                    }
                }

                Write-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Completed
                Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes "Installed $installedCount/$count update(s), RebootRequired: $rebootRequired"
            }
        }
    } catch {
        Write-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Completed
        Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
    }
} else {
    Add-StepResult -Name $stepName -Status 'Skipped' -Stopwatch $sw -Notes '-SkipWindowsUpdate passed'
}

# 8. Reopen any GUI apps that were closed during updates
$stepName = 'Reopen Closed Apps'
Write-StepHeader -Name $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $reopened = Restore-ClosedApp -BeforeApps $runningAppsBefore
    if ($reopened.Count -gt 0) {
        Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes ('Reopened: ' + ($reopened -join ', '))
    } else {
        Add-StepResult -Name $stepName -Status 'OK' -Stopwatch $sw -Notes 'No closed apps needed reopening'
    }
} catch {
    Add-StepResult -Name $stepName -Status 'Failed' -Stopwatch $sw -Notes $_.Exception.Message
}

Write-SafeProgress -Id 1 -Activity "QuietPatch v$script:QuietPatchVersion - System & Security Update" -Completed
$overallStopwatch.Stop()

Write-QuietPatchLog -Message "`n==================== SUMMARY ====================" -Color 'Green'
$summaryText = ($results | Format-Table -AutoSize | Out-String)
Write-Host $summaryText
Add-Content -LiteralPath $logFile -Value $summaryText -ErrorAction SilentlyContinue
Write-QuietPatchLog -Message ('Total time: {0:N1}s' -f $overallStopwatch.Elapsed.TotalSeconds) -Color 'Cyan'
Write-QuietPatchLog -Message "Log saved to: $logFile" -Color 'Gray'

if ($rebootRequired) {
    Write-QuietPatchLog -Message "`n[!] A REBOOT IS REQUIRED to finish installing Windows updates." -Color 'Yellow'
}

if (-not $NoPause) {
    Write-Host ''
    Read-Host 'All done. Press Enter to close this window'
}
