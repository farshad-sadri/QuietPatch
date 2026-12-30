# Security Policy

QuietPatch runs Windows maintenance and software updates with Administrator privileges. Because elevated scripts demand the highest level of trust, this document explains our security architecture, automated supply-chain checks, verification steps, and vulnerability reporting process.

## Supported Versions

| Version | Supported | Notes |
| :--- | :---: | :--- |
| `1.2.x` | Yes | Universal release naming, verified one-line installers, hardened `Program Files` install, CI & SLSA provenance |
| `1.1.x` | Previous supported | Upgrade to `1.2.x` recommended |
| `< 1.1.0` | Upgrade recommended | Legacy `%LOCALAPPDATA%` install path is superseded by `v1.1.0` (run `install.cmd` to migrate automatically) |

## Security Architecture & Threat Model

QuietPatch is designed so that non-admin programs cannot tamper with elevated execution:

1. **Admin-Protected Install Directory (`C:\Program Files\QuietPatch`):**
   - `install.ps1` requests Administrator privileges once and installs executable scripts (`qpatch.ps1`, `qpatch.cmd`, `uninstall.ps1`, `uninstall.cmd`, `VERSION`) into `C:\Program Files\QuietPatch`, which is writable only by Administrators.
   - User-editable configuration (`exclusions.txt`) and logs (`logs\`) live separately under `%LOCALAPPDATA%\QuietPatch`.
   - When upgrading from `v1.0.0`, `install.ps1` automatically removes legacy executable scripts from `%LOCALAPPDATA%\QuietPatch` and removes the legacy User `PATH` entry while preserving your `exclusions.txt` and logs.
2. **Machine `PATH` & Explicit System Binaries:**
   - `C:\Program Files\QuietPatch` is registered in the **Machine `PATH`** (taking precedence over User `PATH`).
   - All `.cmd` wrappers invoke `"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"` explicitly to prevent current-directory or `PATH` hijacking.
   - `install.ps1`, `uninstall.ps1`, and `qpatch.ps1` invoke `powershell.exe`, `explorer.exe`, and `wsl.exe` from explicit Windows system paths (`%SystemRoot%\System32` / `%SystemRoot%`, or `%ProgramFiles%\WSL\wsl.exe`).
3. **WinGet App Execution Alias Validation:**
   - `qpatch.ps1` verifies that `%LOCALAPPDATA%\Microsoft\WindowsApps\winget.exe` is a genuine 0-byte Windows MSIX App Execution Alias (`ReparsePoint` attribute with empty `LinkType`), or falls back to `%ProgramFiles%\WindowsApps\Microsoft.DesktopAppInstaller_*\winget.exe`.
4. **Privilege Separation & Admin-Only Path Enforcement:**
   - User-space tools (`Scoop`, `VS Code` extensions, user-writable `Chocolatey` such as UniGetUI's bundled Chocolatey, and user-writable `python` / `npm`) run **before** UAC elevation under your standard user account.
   - While elevated to Administrator, `qpatch.ps1` refuses to execute `choco.exe`, `python.exe`, `npm`, `dotnet.exe`, or `code` from user-writable directories.
   - For `C:\ProgramData\chocolatey`, `qpatch.ps1` inspects the directory ACL using a locale-independent allowlist of trusted admin/system SIDs (`SYSTEM`, `BUILTIN\Administrators`, `NT SERVICE\TrustedInstaller`) and exact write/delete/ACL-change bitmasks, refusing to run `choco.exe` as Admin if any other identity holds write access.
   - Closed GUI apps are reopened via `%SystemRoot%\explorer.exe` so they resume in standard (non-elevated) user context.
5. **Plain-Text, Zero-Binary, Zero-URL Source:**
   - QuietPatch ships **no** compiled binaries (`.exe`, `.dll`, `.msi`, etc.).
   - Executable scripts (`.ps1`, `.cmd`) contain **no** hardcoded URLs, web downloaders, obfuscation, or dynamic code execution (`Invoke-Expression`, `FromBase64String`, `EncodedCommand`, etc.).
   - `Unblock-File` is called **only** on QuietPatch's own copied files inside `C:\Program Files\QuietPatch` and `exclusions.txt`.

## Automated CI & Supply-Chain Verification

Every push and pull request to `main` is verified by GitHub Actions using SHA-pinned actions and least-privilege permissions:

- **Security CI (`.github/workflows/security-ci.yml`):**
  - Runs Microsoft **PSScriptAnalyzer** using [PSScriptAnalyzerSettings.psd1](PSScriptAnalyzerSettings.psd1) (zero errors/warnings allowed; `PSAvoidUsingWriteHost` excluded because QuietPatch is an interactive CLI).
  - Enforces zero binary files (`.exe`, `.dll`, `.msi`, `.cab`, `.scr`, `.vbs`, `.com`, `.pif`).
  - Scans all `.ps1` and `.cmd` files for forbidden network, download, or obfuscation patterns.
  - Parses all `.ps1` files via the PowerShell AST parser and verifies version consistency across `VERSION`, `qpatch.ps1`, `install.ps1`, and `qpatch.ps1 -Version`.
- **OpenSSF Scorecard (`.github/workflows/scorecard.yml`):**
  - Runs weekly and on every push to `main`, publishing results to GitHub Code Scanning and the OpenSSF Scorecard badge.
- **Verified Releases (`.github/workflows/release.yml`):**
  - Tagged releases (`v*`) are built exclusively by GitHub Actions, packaged cleanly, hashed into `SHA256SUMS.txt`, and attested with **GitHub Artifact Attestations (SLSA Build Provenance)**.
  - When a `VT_API_KEY` repository secret is configured, the release ZIP is automatically uploaded to VirusTotal and the report link is included in the release notes.

## How to Verify a QuietPatch Release

### 1. Verify SLSA Build Provenance (GitHub CLI)

```powershell
gh attestation verify QuietPatch-Windows-Universal-v1.2.0.zip --repo farshad-sadri/QuietPatch
```

This cryptographically proves the ZIP file was built by this repository's public GitHub Actions workflow from the exact public commit.

### 2. Verify SHA-256 Checksums

Download `SHA256SUMS.txt` alongside the release ZIP and compare hashes:

```powershell
Get-FileHash .\QuietPatch-Windows-Universal-v1.2.0.zip -Algorithm SHA256
Get-FileHash .\*.ps1, .\*.cmd -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

### 3. Run the One-Line Local Audit

Inside the extracted folder, run this command. **The output must be completely empty:**

```powershell
Select-String -Path *.ps1,*.cmd -Pattern 'http://|https://|Invoke-WebRequest|Invoke-RestMethod|Invoke-Expression|\biex\b|\birm\b|EncodedCommand|FromBase64String|DownloadString|DownloadFile|Net\.WebClient|Start-BitsTransfer'
```

## VirusTotal & Sandbox Behavior Notes

QuietPatch release archives are clean (`0` vendor detections). Automated dynamic sandboxes (such as CAPE Sandbox and Zenbox on VirusTotal) execute submitted ZIP files inside a temporary folder and log routine Windows maintenance activity. The following sandbox indicators are expected behavior for an unattended PowerShell updater:

- **Execution from `Temp\` & `Sysnative`:** Sandboxes unpack and run ZIP contents directly from `AppData\Local\Temp\`, often from a 32-bit harness process.
- **WMI / CIM calls:** Used for Microsoft Defender status/signature checks and triggering the native Microsoft Store background scan (`MDM_EnterpriseModernAppManagement_AppManagement01.UpdateScanMethod`).
- **DNS lookup to `registry.npmjs.org`:** Triggered by `npm outdated -g --parseable` when checking global npm packages in user-space.
- **`-ExecutionPolicy` flags:** `.cmd` wrappers use `-ExecutionPolicy Bypass` so manually downloaded ZIP archives (which carry a `Zone.Identifier` Mark-of-the-Web stream) can launch after Explorer extraction. Internal self-elevation and the Scheduled Task use `-ExecutionPolicy RemoteSigned` whenever no `Zone.Identifier` stream is present.
- **Unsigned PowerShell scripts (ready for SignPath Foundation):** QuietPatch ships plain-text scripts with its **SignPath.io** / **SignPath Foundation** signing policy and CI pipeline already in place, pending SignPath Foundation's public-visibility and community-adoption criteria (see [CODE_SIGNING_POLICY.md](CODE_SIGNING_POLICY.md)).

## Authenticode Code Signing (SignPath.io)

QuietPatch is licensed under the OSI-approved [MIT License](LICENSE) and is prepared for free open-source Authenticode code signing through **SignPath.io** with certificates issued by **SignPath Foundation**. Full signing governance, team roles, privacy policy, and verification details are published in **[CODE_SIGNING_POLICY.md](CODE_SIGNING_POLICY.md)**.

- **Artifact Configuration:** [`.github/signpath/artifact-configuration.xml`](.github/signpath/artifact-configuration.xml) signs `install.ps1`, `qpatch.ps1`, and `uninstall.ps1`.
- **CI Integration:** [`.github/workflows/release.yml`](.github/workflows/release.yml) submits artifacts via SHA-pinned `signpath/github-action-submit-signing-request@v3.3`, verifies signatures with `Get-AuthenticodeSignature`, and activates automatically once SignPath repository credentials (`SIGNPATH_API_TOKEN` secret and `SIGNPATH_ORGANIZATION_ID` variable) are configured.
- **Verify signed scripts (PowerShell):**

```powershell
Get-AuthenticodeSignature .\install.ps1, .\qpatch.ps1, .\uninstall.ps1 |
    Format-Table Path, Status, @{ Name = 'Signer'; Expression = { $_.SignerCertificate.Subject } } -AutoSize
```

SignPath Foundation issues free certificates once an open-source project demonstrates broader public visibility and community adoption (stars, discussions, and sustained usage). Until we reapply and activate SignPath Foundation signing, plain-text source review, PSScriptAnalyzer CI, OpenSSF Scorecard, `SHA256SUMS.txt`, and GitHub SLSA Artifact Attestations provide end-to-end integrity verification.

## Reporting a Vulnerability

If you discover a security issue in QuietPatch, please **do not** open a public issue with exploit details. Instead:

1. Use **GitHub Private Vulnerability Reporting** under the repository's **Security -> Advisories** tab (`https://github.com/farshad-sadri/QuietPatch/security/advisories/new`).
2. Include the QuietPatch version, Windows version, steps to reproduce, and potential impact.
3. We aim to acknowledge reports within 48 hours and publish a fix and security advisory as quickly as possible.
