# Changelog

All notable changes to **QuietPatch** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html):

- **MAJOR** (`X.0.0`): Incompatible or breaking changes
- **MINOR** (`0.X.0`): New features added in a backward-compatible way
- **PATCH** (`0.0.X`): Backward-compatible bug fixes and small improvements

## [Unreleased]

## [1.0.0] - 2026-12-29

### Added
- **8-step unattended updater (`patch-all`)** with live progress bars (`Write-Progress` plus native WinGet/Chocolatey progress output):
  1. Microsoft Defender signature updates
  2. WinGet & Microsoft Store (`msstore`) app upgrades
  3. Microsoft Store background scan (`UpdateScanMethod`)
  4. Chocolatey package upgrades (when installed)
  5. WSL2 kernel updates (when enabled)
  6. Developer tool updates (`pip`, global `npm`, `.NET` tools, and VS Code extensions)
  7. Windows Security & OS updates via native WUA COM API without forcing a restart
  8. Automatic reopening of GUI apps closed during updates via `explorer.exe`
- **CLI flags** including `-SkipWindowsUpdate`, `-IncludeUnknown`, `-NoPause` (alias `-AutoClose`), `-NoElevate`, and `-Version`
- **Exclusion management (`exclusions.txt`)** with automatic package pinning in WinGet and Chocolatey (no hardcoded personal exclusions)
- **Before/after diff logging** saved to `%LOCALAPPDATA%\QuietPatch\logs\` (`[UPDATED]`, `[NOT UPDATED]`, `[EXCLUDED]`, `Already up to date`, reboot notice, and summary table) with automatic retention of the 40 most recent log files
- **Installer and uninstaller (`install.cmd` / `install.ps1` and `uninstall.cmd` / `uninstall.ps1`)** supporting `%LOCALAPPDATA%\QuietPatch`, script unblocking, User `PATH` setup, optional Zero-UAC `QuietPatch` Scheduled Task (daily at 3:00 AM + instant manual trigger), and `-NoPause`
- **Version tracking** via `VERSION`, `patch-all -Version`, and this `CHANGELOG.md`
- **Bilingual documentation** in English (`README.md`) and Persian (`README.fa.md`) under the MIT License
