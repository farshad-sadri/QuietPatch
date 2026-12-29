<#
.SYNOPSIS
    QuietPatch - Unattended, single-command security & application updater for Windows with progress display.

.DESCRIPTION
    - Runs user-space updaters (Scoop / VS Code extensions) before elevating once to Administrator.
    - Respects user-defined package exclusions from exclusions.txt (via automatic WinGet/Chocolatey pinning + filtering).
    - Snapshots running GUI apps before updates and automatically reopens any that were closed during updates.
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

$script:QuietPatchVersion = '1.0.0'

if ($Version) {
    Write-Output "QuietPatch v$script:QuietPatchVersion"
    exit 0
}

$ErrorActionPreference = 'Continue'

# Load exclusions from exclusions.txt if present
$exclusionsFile = Join-Path $PSScriptRoot 'exclusions.txt'
$script:ExcludedPatterns = @()
if (Test-Path $exclusionsFile) {
    $script:ExcludedPatterns = @(
        Get-Content -Path $exclusionsFile -ErrorAction SilentlyContinue |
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

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Refresh PATH from registry
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$env:Path = ($machinePath, $userPath | Where-Object { $_ }) -join ';'

$logDir = Join-Path $env:LOCALAPPDATA 'QuietPatch\logs'

# Run user-context tools BEFORE elevating
if (-not (Test-IsAdmin) -and -not $NoElevate) {
    $scoopCmd = $null
    try { $scoopCmd = Get-Command scoop -ErrorAction SilentlyContinue } catch {}
    if ($scoopCmd) {
        Write-Host "`n[User-Space] Updating Scoop packages..." -ForegroundColor Cyan
        try {
            & scoop update
            & scoop update *
        } catch {
            Write-Host "Scoop warning: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }

    $codeCmd = $null
    try { $codeCmd = Get-Command code -ErrorAction SilentlyContinue } catch {}
    if ($codeCmd) {
        Write-Host "`n[User-Space] Updating VS Code extensions..." -ForegroundColor Cyan
        $userToolLog = Join-Path $logDir 'user-tools-pending.txt'
        $userToolDir = Split-Path $userToolLog -Parent
        if (-not (Test-Path $userToolDir)) { New-Item -ItemType Directory -Path $userToolDir -Force | Out-Null }
        $utLines = @()
        try {
            $extBefore = @{}
            foreach ($line in (& $codeCmd.Source --list-extensions --show-versions 2>$null)) {
                if ($line -match '^([^@]+)@(.+)$') { $extBefore[$matches[1]] = $matches[2] }
            }
            & $codeCmd.Source --update-extensions
            $extAfter = @{}
            foreach ($line in (& $codeCmd.Source --list-extensions --show-versions 2>$null)) {
                if ($line -match '^([^@]+)@(.+)$') { $extAfter[$matches[1]] = $matches[2] }
            }
            $updatedExt = @()
            foreach ($k in $extAfter.Keys) {
                if ($extBefore.ContainsKey($k) -and $extBefore[$k] -ne $extAfter[$k]) {
                    $updatedExt += "  [UPDATED] VS Code ext $k`: $($extBefore[$k]) -> $($extAfter[$k])"
                }
            }
            if ($updatedExt.Count -gt 0) {
                $utLines += "VS Code extensions: updated $($updatedExt.Count) of $($extAfter.Count)"
                $utLines += $updatedExt
            } else {
                $utLines += "VS Code extensions: Already up to date ($($extAfter.Count) installed)"
            }
        } catch {
            $utLines += "VS Code extensions warning: $($_.Exception.Message)"
        }
        $utLines | Set-Content -Path $userToolLog -Encoding UTF8 -ErrorAction SilentlyContinue
        foreach ($ul in $utLines) { Write-Host $ul -ForegroundColor Gray }
    }

    Write-Host "`nElevating once to Administrator to avoid repeated UAC prompts..." -ForegroundColor Yellow
    $argList = @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', "`"$PSCommandPath`"",
        '-ElevatedChild',
        '-SkipUserTools'
    )
    if ($SkipWindowsUpdate) { $argList += '-SkipWindowsUpdate' }
    if ($IncludeUnknown)    { $argList += '-IncludeUnknown' }
    if ($NoPause)           { $argList += '-NoPause' }

    try {
        $proc = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList -Wait -PassThru
        exit $proc.ExitCode
    } catch {
        Write-Host "Elevation cancelled or failed: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

# Setup logging directory (avoid Start-Transcript so native WinGet/Choco progress bars render properly)
if (-not (Test-Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logFile = Join-Path $logDir "quietpatch-$timestamp.log"
$wingetLogFile = Join-Path $logDir "winget-$timestamp.log"

Get-ChildItem -Path $logDir -Filter '*.log' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -Skip 40 |
    Remove-Item -Force -ErrorAction SilentlyContinue

function Write-Log {
    param([string]$Message, [string]$Color = 'White')
    Write-Host $Message -ForegroundColor $Color
    $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Message
    Add-Content -Path $logFile -Value $line -ErrorAction SilentlyContinue
}

function Get-RunningGuiApps {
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
        try { $exePath = $p.Path } catch {}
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

function Restore-ClosedApps {
    param([array]$BeforeApps)
    if (-not $BeforeApps -or $BeforeApps.Count -eq 0) { return @() }

    $reopened = @()
    $startApps = $null
    $appxPkgs = $null

    foreach ($app in $BeforeApps) {
        $stillRunning = Get-Process -Name $app.Name -ErrorAction SilentlyContinue
        if ($stillRunning) { continue }

        try {
            if ($app.Path -like "$env:ProgramFiles\WindowsApps\*") {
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
                    Start-Process -FilePath 'explorer.exe' -ArgumentList "shell:AppsFolder\$($match.AppID)"
                    $reopened += $app.Name
                }
            } elseif (Test-Path $app.Path) {
                # Launch via explorer.exe so GUI apps open in normal user context
                Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$($app.Path)`""
                $reopened += $app.Name
            }
        } catch {
            Write-Log "Could not reopen $($app.Name): $($_.Exception.Message)" 'Yellow'
        }
    }
    return $reopened
}

function Get-WingetUpgradeItems {
    param(
        [switch]$IncludeUnknownFlag,
        [string]$Source
    )

    $args = @('upgrade', '--accept-source-agreements', '--disable-interactivity')
    if ($IncludeUnknownFlag) { $args += '--include-unknown' }
    if ($Source) { $args += @('--source', $Source) }

    $lines = & winget @args 2>$null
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

        if ($id) {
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

$results = New-Object System.Collections.Generic.List[object]
$overallStopwatch = [Diagnostics.Stopwatch]::StartNew()
$rebootRequired = $false

$totalSteps = 8
$currentStep = 0

function Set-SafeProgress {
    param(
        [int]$Id,
        [int]$ParentId = -1,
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
    } catch {}
}

function Start-StepProgress {
    param([string]$Name)
    $script:currentStep++
    $pct = [int](($script:currentStep - 1) / $script:totalSteps * 100)
    Set-SafeProgress -Id 1 -Activity "QuietPatch v$script:QuietPatchVersion - System & Security Update" -Status "Step $script:currentStep of $script:totalSteps`: $Name" -PercentComplete $pct
    Write-Log "`n============================================================" 'DarkGray'
    Write-Log ">>> [$script:currentStep/$script:totalSteps] $Name" 'Cyan'
    Write-Log "============================================================" 'DarkGray'
}

function Complete-Step {
    param([string]$Name, [string]$Status, [Diagnostics.Stopwatch]$Stopwatch, [string]$Notes)
    $Stopwatch.Stop()
    $results.Add([PSCustomObject]@{
        Step     = $Name
        Status   = $Status
        Duration = "{0:N1}s" -f $Stopwatch.Elapsed.TotalSeconds
        Notes    = if ($Notes.Length -gt 80) { $Notes.Substring(0, 77) + '...' } else { $Notes }
    })
    Write-Log "[$Name] $Status - $Notes" 'Gray'
}

Write-Log "=== QuietPatch v$script:QuietPatchVersion ===" 'Cyan'

# Snapshot running GUI apps before any updates run
$runningAppsBefore = Get-RunningGuiApps
if ($runningAppsBefore.Count -gt 0) {
    Write-Log ("Tracking {0} open app(s) to reopen if closed during updates: {1}" -f $runningAppsBefore.Count, (($runningAppsBefore | ForEach-Object { $_.Name }) -join ', ')) 'DarkCyan'
}

# 1. Microsoft Defender Signatures
$stepName = 'Microsoft Defender Signatures'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    if (Get-Command Update-MpSignature -ErrorAction SilentlyContinue) {
        $beforeSig = $null
        $afterSig = $null
        try { $beforeSig = (Get-MpComputerStatus -ErrorAction SilentlyContinue).AntivirusSignatureVersion } catch {}
        Update-MpSignature -ErrorAction Stop
        try { $afterSig = (Get-MpComputerStatus -ErrorAction SilentlyContinue).AntivirusSignatureVersion } catch {}

        if ($beforeSig -and $afterSig -and $beforeSig -ne $afterSig) {
            Write-Log "  [UPDATED] Defender Signatures: $beforeSig -> $afterSig" 'Green'
            Complete-Step $stepName 'OK' $sw "Updated: $beforeSig -> $afterSig"
        } elseif ($afterSig) {
            Write-Log "  Already up to date (Signature version: $afterSig)" 'Gray'
            Complete-Step $stepName 'OK' $sw "Already up to date ($afterSig)"
        } else {
            Complete-Step $stepName 'OK' $sw 'Signatures checked/updated'
        }
    } else {
        Complete-Step $stepName 'Skipped' $sw 'Defender cmdlet unavailable'
    }
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

# 2. WinGet Apps (winget + msstore) with exclusions & detailed before/after diff
$stepName = 'WinGet & Store Apps'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $winget = $null
    try { $winget = Get-Command winget -ErrorAction SilentlyContinue } catch {}
    if (-not $winget) {
        Complete-Step $stepName 'Skipped' $sw 'winget not found'
    } else {
        Write-Log 'Refreshing WinGet sources...' 'Gray'
        & winget source update --disable-interactivity

        Write-Log 'Checking pending upgrades & applying exclusions...' 'Gray'
        $upgradeItems = @(Get-WingetUpgradeItems -IncludeUnknownFlag:$IncludeUnknown)
        $excludedBefore = @($upgradeItems | Where-Object { $_.Excluded })
        $allowedBefore = @($upgradeItems | Where-Object { -not $_.Excluded })

        $unpinnedExcluded = @()
        $excludedCount = $excludedBefore.Count
        foreach ($item in $excludedBefore) {
            Write-Log "  [EXCLUDED] $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" 'Yellow'
            & winget pin add --id $item.Id --blocking --accept-source-agreements --disable-interactivity 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                $unpinnedExcluded += $item.Id
            }
        }

        $mainExit = 0
        $updatedCount = 0
        $notUpdatedCount = 0

        if ($allowedBefore.Count -eq 0) {
            Write-Log '  All WinGet apps are already up to date.' 'Gray'
        } else {
            Write-Log "Found $($allowedBefore.Count) pending WinGet upgrade(s):" 'White'
            foreach ($item in $allowedBefore) {
                Write-Log "  [PENDING] $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" 'White'
            }

            if ($unpinnedExcluded.Count -gt 0) {
                # Safety fallback: upgrade non-excluded items one by one if pinning failed
                Write-Log "Upgrading $($allowedBefore.Count) allowed package(s) individually (fallback filter active)..." 'Gray'
                foreach ($item in $allowedBefore) {
                    Write-Log "Upgrading $($item.Name) [$($item.Id)]..." 'White'
                    & winget upgrade --id $item.Id --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity --log $wingetLogFile
                }
            } else {
                # Note: --log is only supported for single-package upgrades in winget, not with --all
                $wgArgs = @(
                    'upgrade', '--all',
                    '--silent',
                    '--accept-package-agreements',
                    '--accept-source-agreements',
                    '--disable-interactivity'
                )
                if ($IncludeUnknown) {
                    $wgArgs += '--include-unknown'
                }
                & winget @wgArgs
            }
            $mainExit = $LASTEXITCODE

            $afterItems = @(Get-WingetUpgradeItems -IncludeUnknownFlag:$IncludeUnknown)
            $afterIds = @{}
            foreach ($ai in $afterItems) { $afterIds[$ai.Id.ToLowerInvariant()] = $ai }

            foreach ($item in $allowedBefore) {
                $key = $item.Id.ToLowerInvariant()
                if (-not $afterIds.ContainsKey($key)) {
                    $updatedCount++
                    Write-Log "  [UPDATED] $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" 'Green'
                } else {
                    $notUpdatedCount++
                    Write-Log "  [NOT UPDATED] $($item.Name) [$($item.Id)]: $($item.Version) (Available: $($item.Available))" 'Yellow'
                }
            }
        }

        # Explicitly run msstore source pass too (with same exclusion protection)
        $msItems = @(Get-WingetUpgradeItems -Source 'msstore')
        $msExcluded = @($msItems | Where-Object { $_.Excluded })
        $msUnpinned = @()
        foreach ($item in $msExcluded) {
            Write-Log "  [EXCLUDED] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" 'Yellow'
            & winget pin add --id $item.Id --blocking --accept-source-agreements --disable-interactivity 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { $msUnpinned += $item.Id }
        }
        $msAllowed = @($msItems | Where-Object { -not $_.Excluded })
        $msUpdatedCount = 0
        $msNotUpdatedCount = 0
        if ($msAllowed.Count -eq 0) {
            Write-Log '  Microsoft Store (winget msstore): already up to date.' 'Gray'
        } else {
            Write-Log "Updating $($msAllowed.Count) Microsoft Store package(s) via winget msstore..." 'Gray'
            foreach ($item in $msAllowed) {
                Write-Log "  [PENDING] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" 'White'
            }
            if ($msUnpinned.Count -gt 0) {
                foreach ($item in $msAllowed) {
                    & winget upgrade --id $item.Id --exact --source msstore --silent --accept-package-agreements --accept-source-agreements --disable-interactivity --log $wingetLogFile
                }
            } else {
                & winget upgrade --all --source msstore --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
            }
            $msAfter = @(Get-WingetUpgradeItems -Source 'msstore')
            $msAfterIds = @{}
            foreach ($ai in $msAfter) { $msAfterIds[$ai.Id.ToLowerInvariant()] = $ai }
            foreach ($item in $msAllowed) {
                $key = $item.Id.ToLowerInvariant()
                if (-not $msAfterIds.ContainsKey($key)) {
                    $msUpdatedCount++
                    Write-Log "  [UPDATED] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) -> $($item.Available)" 'Green'
                } else {
                    $msNotUpdatedCount++
                    Write-Log "  [NOT UPDATED] (msstore) $($item.Name) [$($item.Id)]: $($item.Version) (Available: $($item.Available))" 'Yellow'
                }
            }
        }

        $totalUpdated = $updatedCount + $msUpdatedCount
        $totalPending = $allowedBefore.Count + $msAllowed.Count
        if ($mainExit -eq 0 -or $mainExit -eq -1978335189) {
            if ($totalPending -eq 0) {
                Complete-Step $stepName 'OK' $sw "Already up to date (excluded: $excludedCount)"
            } else {
                Complete-Step $stepName 'OK' $sw "Updated $totalUpdated/$totalPending (excluded: $excludedCount)"
            }
        } else {
            Complete-Step $stepName 'Warning' $sw "Updated $totalUpdated/$totalPending, exit code $mainExit (excluded: $excludedCount)"
        }
    }
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

# 3. Microsoft Store Native App Update Trigger
$stepName = 'Microsoft Store Background Update'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $mdmObj = Get-CimInstance -Namespace 'root\cimv2\mdm\dmmap' -ClassName 'MDM_EnterpriseModernAppManagement_AppManagement01' -ErrorAction SilentlyContinue
    if ($mdmObj) {
        $res = Invoke-CimMethod -InputObject $mdmObj -MethodName 'UpdateScanMethod' -ErrorAction SilentlyContinue
        Complete-Step $stepName 'OK' $sw "Background Store scan triggered (ReturnValue: $($res.ReturnValue); Store updates download/install asynchronously)"
    } else {
        Complete-Step $stepName 'Skipped' $sw 'MDM Store class unavailable'
    }
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

# 4. Chocolatey Packages (with exclusions & detailed before/after diff)
$stepName = 'Chocolatey Packages'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $chocoPath = $null
    $chocoCmd = $null
    try { $chocoCmd = Get-Command choco -ErrorAction SilentlyContinue } catch {}
    if ($chocoCmd) {
        $chocoPath = $chocoCmd.Source
    } elseif (Test-Path "$env:LOCALAPPDATA\UniGetUI\Chocolatey\bin\choco.exe") {
        $chocoPath = "$env:LOCALAPPDATA\UniGetUI\Chocolatey\bin\choco.exe"
    } elseif (Test-Path 'C:\ProgramData\chocolatey\bin\choco.exe') {
        $chocoPath = 'C:\ProgramData\chocolatey\bin\choco.exe'
    }

    if (-not $chocoPath) {
        Complete-Step $stepName 'Skipped' $sw 'choco not installed'
    } else {
        $chocoOutdatedBefore = @(& $chocoPath outdated -r 2>$null | ForEach-Object {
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
                & $chocoPath pin add -n="$($pkg.Id)" 2>$null | Out-Null
                Write-Log "  [EXCLUDED] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)" 'Yellow'
            } elseif ($pkg.Pinned) {
                Write-Log "  [PINNED] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)" 'Yellow'
            } else {
                $eligibleBefore += $pkg
            }
        }

        if ($eligibleBefore.Count -eq 0) {
            Write-Log '  All Chocolatey packages are already up to date.' 'Gray'
            $exclText = if ($chocoExcept.Count -gt 0) { " (excluded: $($chocoExcept.Count))" } else { '' }
            Complete-Step $stepName 'OK' $sw "Already up to date$exclText"
        } else {
            foreach ($pkg in $eligibleBefore) {
                Write-Log "  [PENDING] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)" 'White'
            }
            if ($chocoExcept.Count -gt 0) {
                $exceptArg = "--except=$($chocoExcept -join ',')"
                Write-Log "Excluding Chocolatey packages: $($chocoExcept -join ', ')" 'Yellow'
                & $chocoPath upgrade all -y $exceptArg
            } else {
                & $chocoPath upgrade all -y
            }
            $chocoExit = $LASTEXITCODE

            $chocoOutdatedAfter = @(& $chocoPath outdated -r 2>$null | ForEach-Object {
                $parts = $_ -split '\|'
                if ($parts.Count -ge 4) { $parts[0].Trim().ToLowerInvariant() }
            })
            $chocoUpdated = 0
            foreach ($pkg in $eligibleBefore) {
                if ($chocoOutdatedAfter -notcontains $pkg.Id.ToLowerInvariant()) {
                    $chocoUpdated++
                    Write-Log "  [UPDATED] $($pkg.Id): $($pkg.Current) -> $($pkg.Available)" 'Green'
                } else {
                    Write-Log "  [NOT UPDATED] $($pkg.Id): $($pkg.Current) (Available: $($pkg.Available))" 'Yellow'
                }
            }
            Complete-Step $stepName 'OK' $sw "Updated $chocoUpdated/$($eligibleBefore.Count) (exit code: $chocoExit)"
        }
    }
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

# 5. WSL2 Kernel
$stepName = 'WSL2 Kernel'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $wsl = $null
    try { $wsl = Get-Command wsl -ErrorAction SilentlyContinue } catch {}
    if (-not $wsl) {
        Complete-Step $stepName 'Skipped' $sw 'wsl not found'
    } else {
        $null = & wsl --status 2>$null
        if ($LASTEXITCODE -ne 0) {
            Complete-Step $stepName 'Skipped' $sw 'WSL not enabled'
        } else {
            $getWslVer = {
                $vLines = & wsl --version 2>$null | Where-Object { $_ -match 'WSL|Kernel' }
                if ($vLines) { ($vLines | ForEach-Object { ($_ -replace '\s+', ' ').Trim() }) -join '; ' } else { '' }
            }
            $wslBefore = & $getWslVer
            & wsl --update
            $wslAfter = & $getWslVer

            if ($wslBefore -and $wslAfter -and $wslBefore -ne $wslAfter) {
                Write-Log "  [UPDATED] WSL: $wslBefore -> $wslAfter" 'Green'
                Complete-Step $stepName 'OK' $sw "Updated: $wslAfter"
            } elseif ($wslAfter) {
                Write-Log "  Already up to date ($wslAfter)" 'Gray'
                Complete-Step $stepName 'OK' $sw "Already up to date ($wslAfter)"
            } else {
                Complete-Step $stepName 'OK' $sw 'WSL checked/updated'
            }
        }
    }
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

# 6. Developer Tools (pip / npm / dotnet / vscode)
$stepName = 'Developer Tools'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $notes = @()

    # Include user-space tool log collected before elevation (if any)
    $userToolLog = Join-Path $logDir 'user-tools-pending.txt'
    if (Test-Path $userToolLog) {
        $utLines = Get-Content -Path $userToolLog -ErrorAction SilentlyContinue
        foreach ($ul in $utLines) { Write-Log $ul 'Gray' }
        if ($utLines.Count -gt 0) { $notes += $utLines[0] }
        Remove-Item -Path $userToolLog -Force -ErrorAction SilentlyContinue
    }

    $pyCmd = $null
    try { $pyCmd = Get-Command python -ErrorAction SilentlyContinue } catch {}
    if ($pyCmd) {
        $pipBefore = (& $pyCmd.Source -m pip --version 2>$null)
        if ($pipBefore -match 'pip\s+([^\s]+)') { $pipBefore = $matches[1] } else { $pipBefore = '' }
        & $pyCmd.Source -m pip install --upgrade pip --quiet 2>$null
        $pipAfter = (& $pyCmd.Source -m pip --version 2>$null)
        if ($pipAfter -match 'pip\s+([^\s]+)') { $pipAfter = $matches[1] } else { $pipAfter = '' }

        if ($pipBefore -and $pipAfter -and $pipBefore -ne $pipAfter) {
            Write-Log "  [UPDATED] pip: $pipBefore -> $pipAfter" 'Green'
            $notes += "pip: $pipBefore -> $pipAfter"
        } elseif ($pipAfter) {
            Write-Log "  pip: Already up to date ($pipAfter)" 'Gray'
            $notes += "pip: up to date ($pipAfter)"
        } else {
            $notes += 'pip checked'
        }
    }

    $npmCmd = $null
    try { $npmCmd = Get-Command npm -ErrorAction SilentlyContinue } catch {}
    if ($npmCmd) {
        $npmOutdatedBefore = @(& $npmCmd.Source outdated -g --parseable 2>$null)
        if ($npmOutdatedBefore.Count -eq 0) {
            Write-Log '  npm global packages: Already up to date' 'Gray'
            $notes += 'npm: up to date'
        } else {
            & $npmCmd.Source update -g 2>$null
            $npmOutdatedAfter = @(& $npmCmd.Source outdated -g --parseable 2>$null)
            $npmDiff = $npmOutdatedBefore.Count - $npmOutdatedAfter.Count
            Write-Log "  [UPDATED] npm global packages: $npmDiff/$($npmOutdatedBefore.Count) updated" 'Green'
            $notes += "npm: $npmDiff/$($npmOutdatedBefore.Count) updated"
        }
    }

    $dotnetCmd = $null
    try { $dotnetCmd = Get-Command dotnet -ErrorAction SilentlyContinue } catch {}
    if ($dotnetCmd) {
        $sdks = & $dotnetCmd.Source --list-sdks 2>$null
        if ($sdks) {
            $dtOut = @(& $dotnetCmd.Source tool update --all --global 2>$null)
            $dtUpdated = @($dtOut | Where-Object { $_ -match 'was successfully updated' })
            if ($dtUpdated.Count -gt 0) {
                foreach ($dl in $dtUpdated) { Write-Log "  [UPDATED] $dl" 'Green' }
                $notes += "dotnet tools: $($dtUpdated.Count) updated"
            } else {
                Write-Log '  dotnet global tools: Already up to date' 'Gray'
                $notes += 'dotnet tools: up to date'
            }
        }
    }

    if (-not $SkipUserTools) {
        $codeCmd = $null
        try { $codeCmd = Get-Command code -ErrorAction SilentlyContinue } catch {}
        if ($codeCmd) {
            $extBefore = @{}
            foreach ($line in (& $codeCmd.Source --list-extensions --show-versions 2>$null)) {
                if ($line -match '^([^@]+)@(.+)$') { $extBefore[$matches[1]] = $matches[2] }
            }
            & $codeCmd.Source --update-extensions
            $extAfter = @{}
            foreach ($line in (& $codeCmd.Source --list-extensions --show-versions 2>$null)) {
                if ($line -match '^([^@]+)@(.+)$') { $extAfter[$matches[1]] = $matches[2] }
            }
            $vsUpdated = 0
            foreach ($k in $extAfter.Keys) {
                if ($extBefore.ContainsKey($k) -and $extBefore[$k] -ne $extAfter[$k]) {
                    $vsUpdated++
                    Write-Log "  [UPDATED] VS Code ext $k`: $($extBefore[$k]) -> $($extAfter[$k])" 'Green'
                }
            }
            if ($vsUpdated -eq 0) {
                Write-Log "  VS Code extensions: Already up to date ($($extAfter.Count) installed)" 'Gray'
                $notes += "vscode: up to date ($($extAfter.Count))"
            } else {
                $notes += "vscode: $vsUpdated updated"
            }
        }
    }

    $msg = if ($notes.Count -eq 0) { 'None detected' } else { $notes -join ', ' }
    Complete-Step $stepName 'OK' $sw $msg
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

# 7. Windows Security & OS Updates (Native WUA COM API with per-item progress)
$stepName = 'Windows Security & OS Updates'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
if (-not $SkipWindowsUpdate) {
    try {
        if (-not (Test-IsAdmin)) {
            Complete-Step $stepName 'Skipped' $sw 'Requires Administrator'
        } else {
            $session = New-Object -ComObject 'Microsoft.Update.Session'
            $searcher = $session.CreateUpdateSearcher()
            Write-Log 'Searching for Windows updates...' 'Gray'
            Set-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Status 'Searching for updates...' -PercentComplete 10
            $searchResult = $searcher.Search("IsInstalled=0 and Type='Software' and IsHidden=0")

            $count = $searchResult.Updates.Count
            if ($count -eq 0) {
                Set-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Completed
                Complete-Step $stepName 'OK' $sw 'Windows is already up to date'
            } else {
                Write-Log "Found $count Windows update(s):" 'Yellow'
                $downloader = $session.CreateUpdateDownloader()
                $installer = $session.CreateUpdateInstaller()
                $installedCount = 0

                for ($i = 0; $i -lt $count; $i++) {
                    $u = $searchResult.Updates.Item($i)
                    $pct = [int](($i / $count) * 100)
                    Write-Log ("  [{0}/{1}] {2}" -f ($i + 1), $count, $u.Title) 'White'

                    if (-not $u.EulaAccepted) { $u.AcceptEula() }

                    $singleCol = New-Object -ComObject 'Microsoft.Update.UpdateColl'
                    $null = $singleCol.Add($u)

                    Set-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Status ("Downloading [{0}/{1}]: {2}" -f ($i + 1), $count, $u.Title) -PercentComplete $pct
                    $downloader.Updates = $singleCol
                    $null = $downloader.Download()

                    if ($u.IsDownloaded) {
                        Set-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Status ("Installing [{0}/{1}]: {2}" -f ($i + 1), $count, $u.Title) -PercentComplete $pct
                        $installer.Updates = $singleCol
                        $instRes = $installer.Install()
                        if ($instRes.RebootRequired) { $rebootRequired = $true }
                        if ($instRes.ResultCode -eq 2 -or $instRes.ResultCode -eq 3) {
                            $installedCount++
                            Write-Log "  [UPDATED] $($u.Title)" 'Green'
                        } else {
                            Write-Log "  [FAILED] $($u.Title) (ResultCode: $($instRes.ResultCode))" 'Red'
                        }
                    } else {
                        Write-Log "  [FAILED] $($u.Title) (download failed)" 'Red'
                    }
                }

                Set-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Completed
                Complete-Step $stepName 'OK' $sw "Installed $installedCount/$count update(s), RebootRequired: $rebootRequired"
            }
        }
    } catch {
        Set-SafeProgress -Id 2 -ParentId 1 -Activity 'Windows Update' -Completed
        Complete-Step $stepName 'Failed' $sw $_.Exception.Message
    }
} else {
    Complete-Step $stepName 'Skipped' $sw '-SkipWindowsUpdate passed'
}

# 8. Reopen any GUI apps that were closed during updates
$stepName = 'Reopen Closed Apps'
Start-StepProgress $stepName
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $reopened = Restore-ClosedApps -BeforeApps $runningAppsBefore
    if ($reopened.Count -gt 0) {
        Complete-Step $stepName 'OK' $sw ("Reopened: " + ($reopened -join ', '))
    } else {
        Complete-Step $stepName 'OK' $sw 'No closed apps needed reopening'
    }
} catch {
    Complete-Step $stepName 'Failed' $sw $_.Exception.Message
}

Set-SafeProgress -Id 1 -Activity "QuietPatch v$script:QuietPatchVersion - System & Security Update" -Completed
$overallStopwatch.Stop()

Write-Log "`n==================== SUMMARY ====================" 'Green'
$summaryText = ($results | Format-Table -AutoSize | Out-String)
Write-Host $summaryText
Add-Content -Path $logFile -Value $summaryText -ErrorAction SilentlyContinue
Write-Log ("Total time: {0:N1}s" -f $overallStopwatch.Elapsed.TotalSeconds) 'Cyan'
Write-Log "Log saved to: $logFile" 'Gray'

if ($rebootRequired) {
    Write-Log "`n[!] A REBOOT IS REQUIRED to finish installing Windows updates." 'Yellow'
}

if (-not $NoPause) {
    Write-Host ''
    Read-Host 'All done. Press Enter to close this window'
}
