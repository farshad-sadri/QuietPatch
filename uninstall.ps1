<#
.SYNOPSIS
    Uninstalls QuietPatch, PATH entry, and Scheduled Task.
#>
[CmdletBinding()]
param(
    [switch]$RemoveTaskOnly,
    [switch]$NoPause
)

$ErrorActionPreference = 'Continue'

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

$taskExists = Get-ScheduledTask -TaskName 'QuietPatch' -ErrorAction SilentlyContinue
if ($taskExists) {
    if (Test-IsAdmin) {
        Unregister-ScheduledTask -TaskName 'QuietPatch' -Confirm:$false -ErrorAction SilentlyContinue
        Write-Host '[OK] Removed Scheduled Task "QuietPatch".' -ForegroundColor Green
        if ($RemoveTaskOnly) { exit 0 }
    } else {
        Write-Host 'Requesting Administrator permission to remove Scheduled Task "QuietPatch"...' -ForegroundColor Yellow
        $null = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass',
            '-File', "`"$PSCommandPath`"",
            '-RemoveTaskOnly'
        ) -Wait -PassThru
    }
} elseif ($RemoveTaskOnly) {
    exit 0
}

$installDir = Join-Path $env:LOCALAPPDATA 'QuietPatch'
$currentPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($currentPath) {
    $filtered = ($currentPath -split ';' | Where-Object { $_ -ne '' -and $_ -ne $installDir }) -join ';'
    [Environment]::SetEnvironmentVariable('Path', $filtered, 'User')
    Write-Host '[OK] Removed from User PATH.' -ForegroundColor Green
}

if (Test-Path $installDir) {
    Remove-Item -Path $installDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "[OK] Removed folder: $installDir" -ForegroundColor Green
}

Write-Host ''
if (-not $NoPause) {
    Read-Host 'Uninstall complete. Press Enter to close'
} else {
    Write-Host 'Uninstall complete.' -ForegroundColor Green
}
