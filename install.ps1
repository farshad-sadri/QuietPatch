<#
.SYNOPSIS
    Installs QuietPatch into the admin-protected Program Files directory.
.DESCRIPTION
    - Requests Administrator permission once to install scripts into
      C:\Program Files\QuietPatch (writable only by Administrators).
    - Adds C:\Program Files\QuietPatch to the Machine PATH to prevent
      non-admin PATH hijacking.
    - Stores user-editable exclusions.txt and logs under
      %LOCALAPPDATA%\QuietPatch.
    - Cleans up legacy v1.0.0 executable scripts from %LOCALAPPDATA%\QuietPatch
      and removes the legacy User PATH entry if present.
    - Optionally creates a Zero-UAC Scheduled Task named "QuietPatch".
#>
[CmdletBinding()]
param(
    [switch]$SkipTask,
    [switch]$RegisterTaskOnly,
    [switch]$NoPause,
    [string]$TargetUser = "$env:USERDOMAIN\$env:USERNAME",
    [string]$UserDataDir = (Join-Path -Path $env:LOCALAPPDATA -ChildPath 'QuietPatch')
)

$ErrorActionPreference = 'Stop'
$quietPatchVersion = '1.2.0'
$systemPowerShell = Join-Path -Path $env:SystemRoot -ChildPath 'System32\WindowsPowerShell\v1.0\powershell.exe'
$nativeProgramFiles = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
$installDir = Join-Path -Path $nativeProgramFiles -ChildPath 'QuietPatch'

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList $identity
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Register-QuietPatchTask {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$InstallPath,
        [Parameter(Mandatory)]
        [string]$PowerShellPath,
        [Parameter(Mandatory)]
        [string]$TaskUser
    )

    $targetScript = Join-Path -Path $InstallPath -ChildPath 'qpatch.ps1'
    if (-not (Test-Path -LiteralPath $targetScript -PathType Leaf)) {
        throw "QuietPatch script not found at: $targetScript"
    }

    if ($PSCmdlet.ShouldProcess('QuietPatch', 'Register Scheduled Task')) {
        $action = New-ScheduledTaskAction -Execute $PowerShellPath -Argument "-NoProfile -ExecutionPolicy RemoteSigned -File `"$targetScript`""
        $trigger = New-ScheduledTaskTrigger -Daily -At 3:00AM
        $principal = New-ScheduledTaskPrincipal -UserId $TaskUser -LogonType Interactive -RunLevel Highest
        Register-ScheduledTask -TaskName 'QuietPatch' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
        Write-Host '[OK] Scheduled Task "QuietPatch" registered (Zero-UAC).' -ForegroundColor Green
    }
}

# Elevate once at the start so files go into tamper-protected Program Files
if (-not (Test-IsAdmin)) {
    Write-Host 'Requesting Administrator permission once to install QuietPatch safely into Program Files...' -ForegroundColor Yellow
    $hasMotw = $null -ne (Get-Item -LiteralPath $PSCommandPath -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue)
    $execPolicy = if ($hasMotw) { 'Bypass' } else { 'RemoteSigned' }
    $elevateArgs = @(
        '-NoProfile',
        '-ExecutionPolicy', $execPolicy,
        '-File', "`"$PSCommandPath`"",
        '-TargetUser', "`"$TargetUser`"",
        '-UserDataDir', "`"$UserDataDir`""
    )
    if ($SkipTask)         { $elevateArgs += '-SkipTask' }
    if ($RegisterTaskOnly) { $elevateArgs += '-RegisterTaskOnly' }
    if ($NoPause)          { $elevateArgs += '-NoPause' }

    try {
        $proc = Start-Process -FilePath $systemPowerShell -Verb RunAs -ArgumentList $elevateArgs -Wait -PassThru
        exit $proc.ExitCode
    } catch {
        Write-Host "[!] Installation cancelled or elevation failed: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

if ($RegisterTaskOnly) {
    Register-QuietPatchTask -InstallPath $installDir -PowerShellPath $systemPowerShell -TaskUser $TargetUser
    exit 0
}

Write-Host "=== Installing QuietPatch v$quietPatchVersion ===" -ForegroundColor Cyan

# 1. Create admin-protected install directory
if (-not (Test-Path -LiteralPath $installDir)) {
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
}

# 2. Copy executable scripts & VERSION into Program Files and unblock only those files
$filesToCopy = @('qpatch.ps1', 'qpatch.cmd', 'uninstall.ps1', 'uninstall.cmd', 'VERSION')
foreach ($file in $filesToCopy) {
    $src = Join-Path -Path $PSScriptRoot -ChildPath $file
    $dst = Join-Path -Path $installDir -ChildPath $file
    if (Test-Path -LiteralPath $src -PathType Leaf) {
        Copy-Item -LiteralPath $src -Destination $dst -Force
        Unblock-File -LiteralPath $dst -ErrorAction SilentlyContinue
    }
}

# Remove superseded patch-all scripts from Program Files when upgrading
$oldInstalledScripts = @('patch-all.ps1', 'patch-all.cmd')
foreach ($oldFile in $oldInstalledScripts) {
    $oldPath = Join-Path -Path $installDir -ChildPath $oldFile
    if (Test-Path -LiteralPath $oldPath -PathType Leaf) {
        Remove-Item -LiteralPath $oldPath -Force -ErrorAction SilentlyContinue
    }
}
Write-Host "[OK] Installed protected scripts to: $installDir" -ForegroundColor Green

# 3. Create user data directory and preserve any existing exclusions.txt
if (-not (Test-Path -LiteralPath $UserDataDir)) {
    New-Item -ItemType Directory -Path $UserDataDir -Force | Out-Null
}

$exclSrc = Join-Path -Path $PSScriptRoot -ChildPath 'exclusions.txt'
$exclDst = Join-Path -Path $UserDataDir -ChildPath 'exclusions.txt'
if ((Test-Path -LiteralPath $exclSrc -PathType Leaf) -and -not (Test-Path -LiteralPath $exclDst)) {
    Copy-Item -LiteralPath $exclSrc -Destination $exclDst -Force
    Unblock-File -LiteralPath $exclDst -ErrorAction SilentlyContinue
    Write-Host "[OK] Created user exclusions file: $exclDst" -ForegroundColor Green
} elseif (Test-Path -LiteralPath $exclDst) {
    Write-Host "[OK] Preserved existing exclusions file: $exclDst" -ForegroundColor Green
}

# 4. Legacy v1.0.0 cleanup (remove writable scripts from %LOCALAPPDATA%\QuietPatch)
$legacyScripts = @('patch-all.ps1', 'patch-all.cmd', 'qpatch.ps1', 'qpatch.cmd', 'uninstall.ps1', 'uninstall.cmd')
$removedLegacyCount = 0
foreach ($file in $legacyScripts) {
    $legacyPath = Join-Path -Path $UserDataDir -ChildPath $file
    if (Test-Path -LiteralPath $legacyPath -PathType Leaf) {
        Remove-Item -LiteralPath $legacyPath -Force -ErrorAction SilentlyContinue
        $removedLegacyCount++
    }
}
if ($removedLegacyCount -gt 0) {
    Write-Host "[OK] Cleaned up $removedLegacyCount legacy script(s) from: $UserDataDir" -ForegroundColor Green
}

# Remove legacy User PATH entry if present (case-insensitive)
$currentUserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($currentUserPath) {
    $normalizedUserData = $UserDataDir.TrimEnd('\')
    $userParts = @($currentUserPath -split ';' | Where-Object { $_ -ne '' })
    $filteredUserParts = @($userParts | Where-Object { $_.TrimEnd('\') -ine $normalizedUserData })
    if ($filteredUserParts.Count -ne $userParts.Count) {
        $newUserPath = $filteredUserParts -join ';'
        [Environment]::SetEnvironmentVariable('Path', $newUserPath, 'User')
        Write-Host "[OK] Removed legacy User PATH entry: $UserDataDir" -ForegroundColor Green
    }
}

# 5. Add protected installDir to Machine PATH (case-insensitive)
$currentMachinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$machineParts = @()
if ($currentMachinePath) {
    $machineParts = @($currentMachinePath -split ';' | Where-Object { $_ -ne '' })
}
$normalizedInstallDir = $installDir.TrimEnd('\')
$hasInstallDir = ($machineParts | Where-Object { $_.TrimEnd('\') -ieq $normalizedInstallDir }).Count -gt 0
if (-not $hasInstallDir) {
    $newMachinePath = ($machineParts + $installDir) -join ';'
    [Environment]::SetEnvironmentVariable('Path', $newMachinePath, 'Machine')
    Write-Host "[OK] Added to Machine PATH: $installDir" -ForegroundColor Green
} else {
    Write-Host "[OK] Already in Machine PATH: $installDir" -ForegroundColor Green
}

# 6. Optional Zero-UAC Scheduled Task (no second UAC prompt required)
if (-not $SkipTask) {
    Write-Host ''
    $answer = Read-Host 'Create Zero-UAC Scheduled Task "QuietPatch" (daily at 3:00 AM + instant run without UAC)? [Y/N]'
    if ($answer -match '^[Yy]') {
        try {
            Register-QuietPatchTask -InstallPath $installDir -PowerShellPath $systemPowerShell -TaskUser $TargetUser
        } catch {
            Write-Host "[!] Scheduled Task registration failed: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
}

Write-Host ''
Write-Host 'Installation complete!' -ForegroundColor Green
Write-Host "Protected install folder : $installDir" -ForegroundColor White
Write-Host "User config & logs folder: $UserDataDir" -ForegroundColor White
Write-Host ''
Write-Host 'Open a NEW PowerShell / CMD / Run (Win+R) window and run:' -ForegroundColor White
Write-Host '  qpatch' -ForegroundColor Cyan
Write-Host 'Or for Zero-UAC execution (if Scheduled Task was created):' -ForegroundColor White
Write-Host '  schtasks /run /tn "QuietPatch"' -ForegroundColor Cyan
Write-Host ''
if (-not $NoPause) {
    Read-Host 'Press Enter to close'
}
