<#
.SYNOPSIS
    Uninstalls QuietPatch, Scheduled Task, PATH entries, and installed files.
#>
[CmdletBinding()]
param(
    [switch]$NoPause,
    [string]$UserDataDir = (Join-Path -Path $env:LOCALAPPDATA -ChildPath 'QuietPatch')
)

$ErrorActionPreference = 'Continue'
$systemPowerShell = Join-Path -Path $env:SystemRoot -ChildPath 'System32\WindowsPowerShell\v1.0\powershell.exe'
$nativeProgramFiles = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
$installDir = Join-Path -Path $nativeProgramFiles -ChildPath 'QuietPatch'
$installDirsToRemove = @($installDir)
$programFilesX86 = ${env:ProgramFiles(x86)}
if ($programFilesX86) {
    $x86InstallDir = Join-Path -Path $programFilesX86 -ChildPath 'QuietPatch'
    if ($x86InstallDir -ine $installDir) {
        $installDirsToRemove += $x86InstallDir
    }
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList $identity
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
    Write-Host 'Requesting Administrator permission once to uninstall QuietPatch...' -ForegroundColor Yellow
    $hasMotw = $null -ne (Get-Item -LiteralPath $PSCommandPath -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue)
    $execPolicy = if ($hasMotw) { 'Bypass' } else { 'RemoteSigned' }
    $elevateArgs = @(
        '-NoProfile',
        '-ExecutionPolicy', $execPolicy,
        '-File', "`"$PSCommandPath`"",
        '-UserDataDir', "`"$UserDataDir`""
    )
    if ($NoPause) { $elevateArgs += '-NoPause' }

    try {
        $proc = Start-Process -FilePath $systemPowerShell -Verb RunAs -ArgumentList $elevateArgs -Wait -PassThru
        exit $proc.ExitCode
    } catch {
        Write-Host "[!] Uninstall cancelled or elevation failed: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

Write-Host '=== Uninstalling QuietPatch ===' -ForegroundColor Cyan

# 1. Remove Scheduled Task
$taskExists = Get-ScheduledTask -TaskName 'QuietPatch' -ErrorAction SilentlyContinue
if ($taskExists) {
    Unregister-ScheduledTask -TaskName 'QuietPatch' -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host '[OK] Removed Scheduled Task "QuietPatch".' -ForegroundColor Green
}

# 2. Remove installDir (and any WOW64 x86 folder) from Machine PATH (case-insensitive)
$currentMachinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if ($currentMachinePath) {
    $normalizedInstallDirs = @($installDirsToRemove | ForEach-Object { $_.TrimEnd('\') })
    $machineParts = @($currentMachinePath -split ';' | Where-Object { $_ -ne '' })
    $filteredMachine = @($machineParts | Where-Object { $normalizedInstallDirs -notcontains $_.TrimEnd('\') })
    if ($filteredMachine.Count -ne $machineParts.Count) {
        [Environment]::SetEnvironmentVariable('Path', ($filteredMachine -join ';'), 'Machine')
        Write-Host '[OK] Removed QuietPatch entries from Machine PATH.' -ForegroundColor Green
    }
}

# 3. Remove legacy UserDataDir from User PATH if present (case-insensitive)
$currentUserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($currentUserPath) {
    $normalizedUserData = $UserDataDir.TrimEnd('\')
    $userParts = @($currentUserPath -split ';' | Where-Object { $_ -ne '' })
    $filteredUser = @($userParts | Where-Object { $_.TrimEnd('\') -ine $normalizedUserData })
    if ($filteredUser.Count -ne $userParts.Count) {
        [Environment]::SetEnvironmentVariable('Path', ($filteredUser -join ';'), 'User')
        Write-Host "[OK] Removed legacy entry from User PATH: $UserDataDir" -ForegroundColor Green
    }
}

# 4. Remove protected install folder(s) and user data folder
foreach ($dir in $installDirsToRemove) {
    if (Test-Path -LiteralPath $dir) {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "[OK] Removed folder: $dir" -ForegroundColor Green
    }
}

if (Test-Path -LiteralPath $UserDataDir) {
    Remove-Item -LiteralPath $UserDataDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "[OK] Removed folder: $UserDataDir" -ForegroundColor Green
}

Write-Host ''
if (-not $NoPause) {
    Read-Host 'Uninstall complete. Press Enter to close'
} else {
    Write-Host 'Uninstall complete.' -ForegroundColor Green
}
