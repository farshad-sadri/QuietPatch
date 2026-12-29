<#
.SYNOPSIS
    Installs QuietPatch for the current user.
#>
[CmdletBinding()]
param(
    [switch]$SkipTask,
    [switch]$RegisterTaskOnly,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'
$quietPatchVersion = '1.0.0'

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

$installDir = Join-Path $env:LOCALAPPDATA 'QuietPatch'

function Register-QuietPatchTask {
    $targetScript = Join-Path $installDir 'patch-all.ps1'
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$targetScript`""
    $trigger = New-ScheduledTaskTrigger -Daily -At 3:00AM
    $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
    Register-ScheduledTask -TaskName 'QuietPatch' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
    Write-Host '[OK] Scheduled Task "QuietPatch" registered (Zero-UAC).' -ForegroundColor Green
}

if ($RegisterTaskOnly) {
    Register-QuietPatchTask
    exit 0
}

Write-Host "=== Installing QuietPatch v$quietPatchVersion ===" -ForegroundColor Cyan

if (-not (Test-Path $installDir)) {
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
}

$filesToCopy = @('patch-all.ps1', 'patch-all.cmd', 'uninstall.ps1', 'uninstall.cmd')
foreach ($file in $filesToCopy) {
    $src = Join-Path $PSScriptRoot $file
    $dst = Join-Path $installDir $file
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination $dst -Force
        Unblock-File -Path $dst -ErrorAction SilentlyContinue
    }
}

# Preserve existing exclusions.txt if the user already customized it
$exclSrc = Join-Path $PSScriptRoot 'exclusions.txt'
$exclDst = Join-Path $installDir 'exclusions.txt'
if ((Test-Path $exclSrc) -and -not (Test-Path $exclDst)) {
    Copy-Item -Path $exclSrc -Destination $exclDst -Force
    Unblock-File -Path $exclDst -ErrorAction SilentlyContinue
}

# Add installDir to User PATH
$currentPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$parts = @()
if ($currentPath) {
    $parts = $currentPath -split ';' | Where-Object { $_ -ne '' }
}
if ($parts -notcontains $installDir) {
    $newPath = ($parts + $installDir) -join ';'
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    Write-Host "[OK] Added to User PATH: $installDir" -ForegroundColor Green
} else {
    Write-Host "[OK] Already in User PATH: $installDir" -ForegroundColor Green
}

if (-not $SkipTask) {
    Write-Host ''
    $answer = Read-Host 'Create Zero-UAC Scheduled Task "QuietPatch" (daily at 3:00 AM + instant run without UAC)? [Y/N]'
    if ($answer -match '^[Yy]') {
        if (-not (Test-IsAdmin)) {
            Write-Host 'Requesting Administrator permission once to register Scheduled Task...' -ForegroundColor Yellow
            $proc = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @(
                '-NoProfile', '-ExecutionPolicy', 'Bypass',
                '-File', "`"$PSCommandPath`"",
                '-RegisterTaskOnly'
            ) -Wait -PassThru
            if ($proc.ExitCode -ne 0) {
                Write-Host '[!] Scheduled Task registration was cancelled or failed.' -ForegroundColor Yellow
            }
        } else {
            Register-QuietPatchTask
        }
    }
}

Write-Host ''
Write-Host 'Installation complete!' -ForegroundColor Green
Write-Host 'Open a NEW PowerShell / CMD / Run (Win+R) window and run:' -ForegroundColor White
Write-Host '  patch-all' -ForegroundColor Cyan
Write-Host 'Or for Zero-UAC execution (if Scheduled Task was created):' -ForegroundColor White
Write-Host '  schtasks /run /tn "QuietPatch"' -ForegroundColor Cyan
Write-Host ''
if (-not $NoPause) {
    Read-Host 'Press Enter to close'
}
