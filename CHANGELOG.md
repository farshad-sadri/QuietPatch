# Changelog

All notable changes to **QuietPatch** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html):

- **MAJOR** (`X.0.0`): Incompatible or breaking changes
- **MINOR** (`0.X.0`): New features added in a backward-compatible way
- **PATCH** (`0.0.X`): Backward-compatible bug fixes and small improvements

## [Unreleased]

### Added
- **SignPath.io open-source code signing readiness**: Added [`CODE_SIGNING_POLICY.md`](CODE_SIGNING_POLICY.md) (meeting SignPath Foundation attribution, role, scope, privacy, and verification requirements) and [`.github/signpath/artifact-configuration.xml`](.github/signpath/artifact-configuration.xml) targeting `install.ps1`, `qpatch.ps1`, and `uninstall.ps1`.

### Changed
- **Switched license to OSI-approved MIT License**: Updated `LICENSE`, badges, documentation, and landing page copy from `MITNC-1.1` to the standard **MIT License** to qualify for free open-source Authenticode signing via **SignPath Foundation**.
- **Integrated SignPath.io signing into `.github/workflows/release.yml`**: Added `actions: read` permission, SHA-pinned `actions/upload-artifact@v4.6.2` and `signpath/github-action-submit-signing-request@v3.3`, automatic `Get-AuthenticodeSignature` verification, and conditional release-note attribution. Signing activates automatically once `SIGNPATH_API_TOKEN` and `SIGNPATH_ORGANIZATION_ID` are configured in GitHub repository settings.

### Fixed
- **WOW64 native `Program Files` resolution**: `install.ps1`, `uninstall.ps1`, and `qpatch.ps1` now resolve `$env:ProgramW6432` (falling back to `$env:ProgramFiles`) so launching from a 32-bit process on 64-bit Windows never redirects installs, `Resolve-SafeWinget`, `Test-IsProtectedPath`, `Restore-ClosedApp`, or `WSL2` checks to `Program Files (x86)`. `uninstall.ps1` also cleans up any accidental `Program Files (x86)\QuietPatch` folder and matching Machine `PATH` entry.
- **WinGet per-package upgrade & failure reason reporting (`qpatch.ps1`)**: Step 2 now upgrades allowed packages individually (capturing per-package exit codes and `--log`), skips double-processing `msstore` packages already attempted in the first pass, reports human-readable reasons on `[NOT UPDATED]` lines (including install technology mismatch `0x8A15008E`, elevation restrictions, in-use apps, hash mismatches, and MSI error codes), and marks the step as `Warning` when packages remain un-updated.
- **Pre-elevation user-space Chocolatey support (`qpatch.ps1`)**: User-writable Chocolatey installations (such as UniGetUI's bundled Chocolatey at `%LOCALAPPDATA%\UniGetUI\Chocolatey\bin\choco.exe`) now run during the pre-elevation `[User-Space]` pass and merge their results into Step 4 via `choco-user-pending.json`, while elevated runs continue refusing any user-writable `choco.exe`.
- **`pip` multi-line version parsing (`qpatch.ps1`)**: Added `Get-PipVersion` to coerce `python -m pip --version` output to a single string before regex matching, fixing `Cannot index into a null array.` on Python versions that emit multiple lines (such as Python 3.15), and skipped upgrade attempts when `pip` is unavailable.
- **Hardened VirusTotal release upload (`.github/workflows/release.yml`)**: Added `--fail`, explicit `;filename=$zipName` on the multipart upload, and JSON `.data.id` validation so API errors are caught and VirusTotal records the release archive filename properly.
- **Landing page (`docs/`) sync & one-line installer**: Rendered the verified one-line PowerShell/CMD installer inside the Quick Start card in `docs/index.html` (using the existing `qs_oneline_*` translations), aligned 4 stale `MIT` static HTML fallbacks to `MITNC-1.1`, updated the Roadmap current track to `v1.2.x`, and updated the bilingual technical security summary in `docs/i18n.js` to reflect `ProgramW6432`, `RemoteSigned`, and VirusTotal release scanning.

### Changed
- **Tightened `-ExecutionPolicy` handling**: The Scheduled Task in `install.ps1` now uses `-ExecutionPolicy RemoteSigned`, and internal self-elevation in `install.ps1`, `uninstall.ps1`, and `qpatch.ps1` uses `RemoteSigned` whenever the script has no `Zone.Identifier` Mark-of-the-Web stream (falling back to `Bypass` only when blocked).
- **Updated `SECURITY.md`**: Updated the Supported Versions table for `1.2.x` and added a VirusTotal & Sandbox Behavior Notes section.

## [1.2.0] - 2026-12-29

### Added
- **One-line verified terminal installers** in `README.md`, `README.fa.md`, release notes, and the landing page for both **PowerShell** and **Command Prompt (`cmd`)**, fetching directly from GitHub Releases and verifying SHA-256 against `SHA256SUMS.txt` before running `install.ps1` (no `iex` or raw branch piping).
- **Official GitHub Pages landing site (`docs/`)** prepared for `https://farshad-sadri.github.io/QuietPatch/`, including `.nojekyll`, dynamic release asset lookup, and bilingual (`EN`/`FA`) copy.

### Changed
- **Standardized release package naming & lean contents**: `.github/workflows/release.yml` now builds `QuietPatch-Windows-Universal-v<version>.zip` containing only runtime files (`install.cmd`, `install.ps1`, `qpatch.cmd`, `qpatch.ps1`, `uninstall.cmd`, `uninstall.ps1`, `exclusions.txt`, `VERSION`, `LICENSE`).
- **License updated to MIT + No Capture License (`MITNC-1.1`)** (`LicenseRef-MITNC-1.1`, `https://github.com/the-shop/mitnc`) across `LICENSE`, docs, badges, and landing page.
- Bumped version to `1.2.0` across `VERSION`, `qpatch.ps1`, `install.ps1`, `README.md`, `README.fa.md`, `SECURITY.md`, and `docs/`.

## [1.1.1] - 2026-12-29

### Changed
- Renamed the CLI command and main scripts from `patch-all` (`patch-all.cmd` / `patch-all.ps1`) to `qpatch` (`qpatch.cmd` / `qpatch.ps1`) across scripts, workflows, SVGs, and documentation; `install.ps1` now removes superseded `patch-all` files from `C:\Program Files\QuietPatch` on upgrade.
- Added light and dark GitHub cover banners (`assets/cover-light.svg`, `assets/cover-dark.svg`) and embedded `assets/cover-light.svg` in `README.md` and `README.fa.md`.
- Bumped version to `1.1.1` across `VERSION`, `qpatch.ps1`, `install.ps1`, `README.md`, `README.fa.md`, and `SECURITY.md`.

### Fixed
- Renamed internal logging function `Write-Log` to `Write-QuietPatchLog` in `qpatch.ps1` to resolve PSScriptAnalyzer `PSAvoidOverwritingBuiltInCmdlets` warning on PowerShell Core.
- Updated `.github/workflows/release.yml` to use the verified `actions/attest-build-provenance@v3.0.0` commit SHA (`977bb373ede98d70efdf65b84cb5f73e068dcc2a`) and `shell: pwsh` for the PSScriptAnalyzer release gate.

## [1.1.0] - 2026-12-29

### Security
- **Admin-protected installation (`C:\Program Files\QuietPatch`)**: `install.ps1` now elevates once and installs executable scripts (`patch-all.ps1`, `patch-all.cmd`, `uninstall.ps1`, `uninstall.cmd`, `VERSION`) into `C:\Program Files\QuietPatch` and registers it in **Machine `PATH`**, closing the local privilege escalation risk of writable user directories.
- **Legacy v1.0.0 migration**: Re-running `install.cmd` automatically removes legacy executable scripts from `%LOCALAPPDATA%\QuietPatch` and cleans up the legacy User `PATH` entry while preserving `exclusions.txt` and `logs\`.
- **Hardened `.cmd` wrappers**: `install.cmd`, `patch-all.cmd`, and `uninstall.cmd` now invoke `"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"` explicitly to prevent current-directory or `PATH` hijacking.
- **Strict tool-path verification & privilege separation (`patch-all.ps1`)**:
  - Resolves `powershell.exe`, `explorer.exe`, and `wsl.exe` from explicit Windows system paths (`%SystemRoot%\System32` / `%SystemRoot%`, or `%ProgramFiles%\WSL\wsl.exe`).
  - Validates `%LOCALAPPDATA%\Microsoft\WindowsApps\winget.exe` as a genuine 0-byte Windows MSIX App Execution Alias (`ReparsePoint` with empty `LinkType`), with fallback to `%ProgramFiles%\WindowsApps\Microsoft.DesktopAppInstaller_*\winget.exe`.
  - Runs user-writable tools (`Scoop`, `VS Code` extensions, and user-installed `python`/`npm`) **before** UAC elevation and refuses to run user-writable binaries (`choco.exe`, `python`, `npm`, `dotnet`, `code`) while elevated to Administrator.
  - Verifies `C:\ProgramData\chocolatey` directory ACLs using locale-independent well-known SIDs before running `choco.exe` as Administrator.
  - Validates WinGet and Chocolatey package IDs before pinning.
- **Added `SECURITY.md`** documenting the threat model, supported versions, release verification steps, SignPath.io roadmap, and private vulnerability reporting.

### Added
- **Automated Security CI (`.github/workflows/security-ci.yml`)** with SHA-pinned actions and least-privilege permissions running Microsoft **PSScriptAnalyzer** (`PSScriptAnalyzerSettings.psd1`), zero-binary check, forbidden-pattern scan, PowerShell AST parse check, and version consistency validation.
- **OpenSSF Scorecard workflow (`.github/workflows/scorecard.yml`)** publishing weekly and push-triggered supply-chain results to GitHub Code Scanning and a live badge.
- **Verified Release workflow (`.github/workflows/release.yml`)** building clean release ZIPs, generating `SHA256SUMS.txt`, attesting builds via **GitHub Artifact Attestations (SLSA provenance)**, optionally uploading to **VirusTotal** when `VT_API_KEY` is configured, and publishing via `gh release create`.
- **Dependabot config (`.github/dependabot.yml`)** for weekly GitHub Actions updates.
- **Updated English and Persian documentation** (`README.md`, `README.fa.md`) with Security CI and OpenSSF Scorecard badges, hardened install paths, and verification guides.

### Changed
- `uninstall.ps1` now elevates once to remove the Scheduled Task, Machine `PATH` (plus legacy User `PATH`), `C:\Program Files\QuietPatch`, and `%LOCALAPPDATA%\QuietPatch`.
- Refactored `patch-all.ps1` helper functions and error handling for PSScriptAnalyzer compliance (approved singular verbs, named parameters, no empty `catch` blocks, and `$wingetArgs` instead of `$args`).
- Bumped version to `1.1.0` across `VERSION`, `patch-all.ps1`, and `install.ps1`.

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
