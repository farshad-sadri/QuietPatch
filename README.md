<div align="center">
  <img src="assets/cover-light.svg" alt="QuietPatch — One command. Official sources. Quietly patched." width="100%">
  <p><strong>English</strong> | <a href="README.fa.md">فارسی (Persian)</a></p>
</div>

![Version](https://img.shields.io/badge/version-1.2.0-131e29)
[![Website](https://img.shields.io/badge/website-farshad--sadri.github.io-1d9e49)](https://farshad-sadri.github.io/QuietPatch/)
[![Security CI](https://github.com/farshad-sadri/QuietPatch/actions/workflows/security-ci.yml/badge.svg)](https://github.com/farshad-sadri/QuietPatch/actions/workflows/security-ci.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/farshad-sadri/QuietPatch/badge)](https://scorecard.dev/viewer/?uri=github.com/farshad-sadri/QuietPatch)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20%7C%20macOS%20%26%20Linux%20(Soon)-131e29?logo=windows&logoColor=8ce831)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-1d9e49?logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-none-22c55e)
![Audit](https://img.shields.io/badge/source-100%25%20Plain--Text%20Scripts-1d9e49)

> **QuietPatch** is a free, open-source, single-command updater that keeps your operating system, antivirus, and installed apps patched from **official, standard sources** — quietly, safely, tamper-resistantly, and with zero extra software to install. Visit the official landing page at **[farshad-sadri.github.io/QuietPatch](https://farshad-sadri.github.io/QuietPatch/)**.

---

## 📑 Table of Contents

- [What Is QuietPatch? (Visual Overview)](#overview)
- [Download (Multi-Platform)](#download)
- [Quick Start](#quick-start)
- [Technical Details & Architecture](#technical-details)
- [Security & How to Verify](#security)
- [Uninstall, Versioning & License](#uninstall)

---

<a id="overview"></a>
## 🛡️ What Is QuietPatch?

Today's cyber threats, ransomware, and hacks mostly exploit outdated versions of Windows and everyday apps like browsers, PDF readers, and media players. Staying up to date is your easiest and strongest defense.

The problem is that updates live in too many places — Windows Settings, Defender, Microsoft Store, and dozens of individual apps — so keeping up manually gets tiring and forgotten.

**QuietPatch** fixes that by bringing everything together under **one simple command** (or a quiet nightly schedule), pulling updates exclusively from official channels.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/feature-one-command.svg" alt="All Updates, One Command" width="100%">
      <br>
      <strong>All Updates, One Command</strong>
      <br>
      <sub>Patches Windows, Defender, Store apps, and desktop software in one run.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/feature-official-sources.svg" alt="Official Sources Only" width="100%">
      <br>
      <strong>Official Sources Only</strong>
      <br>
      <sub>Uses Microsoft Update, Defender, Store, WinGet, and official package managers — never untrusted download sites.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/feature-quiet-auto.svg" alt="Quiet & Hassle-Free" width="100%">
      <br>
      <strong>Quiet & Hassle-Free</strong>
      <br>
      <sub>Runs hands-off (or nightly at 3:00 AM), never forces surprise restarts, and reopens closed apps automatically.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/feature-transparent-report.svg" alt="Clear Reports & Zero Bloat" width="100%">
      <br>
      <strong>Clear Reports, Zero Bloat</strong>
      <br>
      <sub>Logs every <code>old -&gt; new</code> version change cleanly, using only built-in OS tools.</sub>
    </td>
  </tr>
</table>

---

<a id="download"></a>
## ⬇️ Download

QuietPatch is designed to grow into a multi-platform updater — Windows is ready today, with macOS and Linux editions planned next.

| Platform | Status | Update Sources | Download |
| :--- | :---: | :--- | :--- |
| **Windows (10 / 11)** | ✅ Ready (`v1.2.0`) | Windows Update, Defender, WinGet, MS Store, Chocolatey, Scoop, WSL2, Dev Tools | [Releases](https://github.com/farshad-sadri/QuietPatch/releases) · [Website](https://farshad-sadri.github.io/QuietPatch/) |
| **macOS (Apple Silicon & Intel)** | 🚧 Coming Soon | `softwareupdate`, Homebrew, Mac App Store (`mas`), Dev Tools | *Planned* |
| **Linux (Ubuntu / Debian / Fedora / Arch)** | 🚧 Coming Soon | `apt` / `dnf` / `pacman`, Flatpak, Snap, `fwupd`, Dev Tools | *Planned* |

---

<a id="quick-start"></a>
## 🚀 Quick Start (Windows)

### Option 1: One-Line Terminal Install (Recommended)

These commands download **only** the latest official `QuietPatch-Windows-Universal-*.zip` release from GitHub, verify its **SHA-256** checksum against `SHA256SUMS.txt`, extract it to a temp folder, and launch `install.ps1` (no `iex` or raw branch piping).

**PowerShell:**

```powershell
[Net.ServicePointManager]::SecurityProtocol=3072; $r=Invoke-RestMethod 'https://api.github.com/repos/farshad-sadri/QuietPatch/releases/latest'; $a=$r.assets|Where-Object{$_.name -like 'QuietPatch-Windows-Universal-*.zip'}|Select-Object -First 1; $s=$r.assets|Where-Object{$_.name -eq 'SHA256SUMS.txt'}|Select-Object -First 1; $d=Join-Path $env:TEMP 'QuietPatch-Install'; Remove-Item $d -Recurse -Force -EA 0; New-Item $d -ItemType Directory -Force|Out-Null; $z=Join-Path $d $a.name; Invoke-WebRequest $a.browser_download_url -OutFile $z; if($s){$sf=Join-Path $d 'SHA256SUMS.txt'; Invoke-WebRequest $s.browser_download_url -OutFile $sf; $h=(Get-FileHash $z -Algorithm SHA256).Hash.ToLower(); if(-not ((Get-Content $sf) -match "^$h\s+")){throw 'SHA-256 mismatch!'}}; Expand-Archive $z $d -Force; & (Join-Path $d 'install.ps1')
```

**Command Prompt (`cmd`):**

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol=3072; $r=Invoke-RestMethod 'https://api.github.com/repos/farshad-sadri/QuietPatch/releases/latest'; $a=$r.assets|Where-Object{$_.name -like 'QuietPatch-Windows-Universal-*.zip'}|Select-Object -First 1; $s=$r.assets|Where-Object{$_.name -eq 'SHA256SUMS.txt'}|Select-Object -First 1; $d=Join-Path $env:TEMP 'QuietPatch-Install'; Remove-Item $d -Recurse -Force -EA 0; New-Item $d -ItemType Directory -Force|Out-Null; $z=Join-Path $d $a.name; Invoke-WebRequest $a.browser_download_url -OutFile $z; if($s){$sf=Join-Path $d 'SHA256SUMS.txt'; Invoke-WebRequest $s.browser_download_url -OutFile $sf; $h=(Get-FileHash $z -Algorithm SHA256).Hash.ToLower(); if(-not ((Get-Content $sf) -match ('^'+$h+'\s+'))){throw 'SHA-256 mismatch!'}}; Expand-Archive $z $d -Force; & (Join-Path $d 'install.ps1')"
```

### Option 2: Manual ZIP Download

1. **Download & extract** the latest `QuietPatch-Windows-Universal-*.zip` from [Releases](https://github.com/farshad-sadri/QuietPatch/releases) into any folder (for example, your `Downloads` folder).
2. **Double-click `install.cmd`.**
   - Requests Administrator permission **once** to install executable scripts into the tamper-protected **`C:\Program Files\QuietPatch`** directory (not writable by non-admin apps).
   - Unblocks **only** QuietPatch's own copied files so Windows does not block downloaded scripts.
   - Adds `C:\Program Files\QuietPatch` to the **Machine `PATH`** (preventing non-admin `PATH` hijacking) and removes any legacy `v1.0.0` scripts and User `PATH` entry from `%LOCALAPPDATA%\QuietPatch`.
   - Stores your editable `exclusions.txt` and logs separately under **`%LOCALAPPDATA%\QuietPatch`**.
   - Optionally creates a **Zero-UAC** Scheduled Task named `QuietPatch` (runs daily at 3:00 AM and lets you trigger updates anytime with zero Administrator popups).
3. **Run updates** from PowerShell, Command Prompt, or **`Win + R`**:

```powershell
qpatch
```

If you chose **`Y`** for the Zero-UAC Scheduled Task during setup, run this instead to skip even the initial prompt:

```powershell
schtasks /run /tn "QuietPatch"
```

### Skipping Specific Apps

To keep a specific app on an older version, add its name or ID (one per line; `#` comments ignored) to `%LOCALAPPDATA%\QuietPatch\exclusions.txt`:

```text
# Example:
ACDSee
Adobe
```

---

<a id="technical-details"></a>
## 🔧 Technical Details & Architecture

### Execution Pipeline (Under the Hood)

1. **Environment Refresh & Pre-Elevation User-Space Pass:** Refreshes `PATH` from both `Machine` and `User` registry scopes. When run non-elevated (without `-NoElevate`), QuietPatch updates user-context tools (`Scoop`, `VS Code` extensions, and user-installed `python`/`npm`) *before* requesting Administrator privileges, storing results in `%LOCALAPPDATA%\QuietPatch\logs\user-tools-pending.txt` so the elevated child merges them into the final report.
2. **Hardened Single-Elevation / Zero-UAC Privilege Model:** Scripts run from the admin-protected `C:\Program Files\QuietPatch` directory and invoke `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe` explicitly. QuietPatch elevates **once** via `Start-Process -Verb RunAs` (`-ElevatedChild -SkipUserTools`) and refuses to execute user-writable binaries while elevated. When the optional `QuietPatch` Scheduled Task is enabled (`LogonType Interactive`, `RunLevel Highest`, daily at 3:00 AM), runs execute with zero prompts.
3. **GUI App Snapshot:** Before any updater runs, `Get-RunningGuiApp` records desktop processes with `MainWindowHandle != 0` (excluding system hosts, terminals, shells, and updater binaries such as `explorer`, `powershell`, `pwsh`, `cmd`, `conhost`, `WindowsTerminal`, `UniGetUI`, `winget`, `choco`, and `msiexec`).
4. **8-Step Update Pipeline:**

| Step | Component | Underlying API / Command | Key Behavior |
| :---: | :--- | :--- | :--- |
| **1** | **Microsoft Defender** | `Update-MpSignature`, `Get-MpComputerStatus` | Compares antivirus signature version before and after update |
| **2** | **WinGet & MS Store** | Verified `winget.exe` (`App Execution Alias`) | Runs default and explicit `msstore` passes with live progress, package ID validation, blocking pins for exclusions, and per-package fallback (`--log`) if pinning fails |
| **3** | **Store Background Scan** | CIM `MDM_EnterpriseModernAppManagement_AppManagement01.UpdateScanMethod` | Triggers Windows Store's native asynchronous updater for inbox apps |
| **4** | **Chocolatey** | `choco outdated -r`, `choco pin add`, `choco upgrade all -y` | While elevated, only runs `choco.exe` from an admin-only ACL directory (`C:\ProgramData\chocolatey`); applies pins and `--except=` |
| **5** | **WSL2 Kernel** | `%SystemRoot%\System32\wsl.exe` (or `%ProgramFiles%\WSL\wsl.exe`) | Invoked from explicit system path; skipped safely when WSL is absent or not enabled |
| **6** | **Developer Tools** | `python -m pip`, `npm outdated/update -g`, `dotnet tool update --all --global`, `code --update-extensions` | User-writable tools run before elevation; elevated pass executes only tools in protected system paths |
| **7** | **Windows Security & OS** | Native WUA COM API (`Microsoft.Update.Session`) | Queries `IsInstalled=0 and Type='Software' and IsHidden=0`, downloads and installs each update individually with `Write-Progress`, tracks `RebootRequired`, **never forces a restart** |
| **8** | **Reopen Closed Apps** | `Get-StartApps`, `Get-AppxPackage`, `%SystemRoot%\explorer.exe` | Restores desktop apps and Store apps (`shell:AppsFolder\<AppID>`) in normal non-elevated user context |

### CLI Flags Reference

| Script / Command | Flag | Description |
| :--- | :--- | :--- |
| `qpatch` | `-SkipWindowsUpdate` | Skips Step 7 (Windows OS update scan/install) for faster app-only sweeps |
| `qpatch` | `-IncludeUnknown` | Passes `--include-unknown` to `winget upgrade` (exclusions still enforced) |
| `qpatch` | `-NoPause` *(alias: `-AutoClose`)* | Exits immediately when finished without waiting for Enter |
| `qpatch` | `-NoElevate` | Runs without requesting Administrator privileges (skips Windows Update) |
| `qpatch` | `-Version` | Prints the installed QuietPatch version (`QuietPatch v1.2.0`) and exits |
| `install.ps1` | `-SkipTask` | Installs files and updates `PATH` without prompting for the Scheduled Task |
| `install.ps1` | `-NoPause` | Closes automatically after installation finishes |
| `uninstall.ps1` | `-NoPause` | Closes automatically after uninstallation finishes |

### Exclusions Engine (`exclusions.txt`)

- Checks `%LOCALAPPDATA%\QuietPatch\exclusions.txt` first, falling back to `exclusions.txt` next to `qpatch.ps1` for portable runs.
- Reads non-empty, non-comment (`#`) lines and escapes them into a case-insensitive regex matched against both package **Name** and **ID**.
- Applies blocking pins in WinGet (`winget pin add --id <id> --blocking`) and Chocolatey (`choco pin add -n="<id>"` plus `--except=...`) after validating package IDs.
- If a WinGet pin fails, QuietPatch switches automatically to upgrading only non-excluded packages one by one so excluded apps are never touched.
- `install.ps1` preserves any existing `%LOCALAPPDATA%\QuietPatch\exclusions.txt` on reinstall or upgrade.

### Logging & Retention

- Logs are saved to `%LOCALAPPDATA%\QuietPatch\logs\quietpatch-YYYYMMDD-HHMMSS.log` (and `winget-YYYYMMDD-HHMMSS.log` when single-package WinGet fallback logging runs).
- Deliberately avoids `Start-Transcript` so native WinGet and Chocolatey live download progress bars render properly.
- Uses structured diff tags: `[PENDING]`, `[UPDATED]`, `[NOT UPDATED]`, `[EXCLUDED]`, `[PINNED]`, `[SKIPPED - Security]`, and `[FAILED]`, followed by a formatted summary table and a reboot notice whenever `RebootRequired` is set.
- Automatically keeps the **40 most recent** `.log` files and prunes older ones.

### File Layout & Compatibility

| File / Path | Purpose |
| :--- | :--- |
| `install.cmd` / `install.ps1` | Admin-protected installer (`C:\Program Files\QuietPatch`), Machine `PATH`, legacy `v1.0.0` cleanup, optional `QuietPatch` Scheduled Task |
| `qpatch.cmd` / `qpatch.ps1` | Main 8-step updater engine with privilege separation, tool-path validation, exclusions, diff logger, and app restorer |
| `uninstall.cmd` / `uninstall.ps1` | Removes Scheduled Task, Machine/User `PATH` entries, `C:\Program Files\QuietPatch`, and `%LOCALAPPDATA%\QuietPatch` |
| `exclusions.txt` | User-editable package exclusion list stored at `%LOCALAPPDATA%\QuietPatch\exclusions.txt` |
| `SECURITY.md` | Security policy, threat model, release verification guide, and private vulnerability reporting |
| `CODE_SIGNING_POLICY.md` | SignPath.io / SignPath Foundation code signing policy, team roles, and verification guide |
| `PSScriptAnalyzerSettings.psd1` | Microsoft PSScriptAnalyzer configuration used by CI |
| `.github/workflows/` | SHA-pinned `security-ci.yml`, `scorecard.yml`, and `release.yml` pipelines |
| `VERSION` / `CHANGELOG.md` | Current release number (`1.2.0`) and Keep a Changelog history |

- **OS:** Windows 10 or Windows 11
- **Shell:** Windows PowerShell 5.1+ (built into Windows)
- **Dependencies:** None — missing optional tools (`choco`, `wsl`, `scoop`, `python`, `npm`, `dotnet`, `code`) are skipped safely.

---

<a id="security"></a>
## 🔒 Security & How to Verify

Full threat model, architecture details, and vulnerability reporting instructions are documented in **[SECURITY.md](SECURITY.md)**.

### Why QuietPatch Is Safe by Design

- **Admin-protected install (`C:\Program Files\QuietPatch`):** Scripts executed by Administrator runs or the nightly Scheduled Task are writable only by Administrators and registered in **Machine `PATH`**, closing local privilege escalation risks.
- **Explicit system binaries & anti-`PATH`-hijacking:** `.cmd` wrappers and `.ps1` scripts invoke `powershell.exe`, `explorer.exe`, and `wsl.exe` from explicit Windows system directories (`%SystemRoot%\System32` / `%SystemRoot%`, or `%ProgramFiles%\WSL\wsl.exe`).
- **WinGet alias validation & Chocolatey ACL checks:** `winget.exe` is verified as a 0-byte Windows MSIX App Execution Alias (`ReparsePoint` with empty `LinkType`), and `choco.exe` runs as Admin only when its directory ACL grants write access exclusively to trusted admin/system SIDs (`SYSTEM`, `Administrators`, `TrustedInstaller`).
- **Strict privilege separation:** User-writable tools (`Scoop`, `VS Code` extensions, user-installed `python`/`npm`) run **before** UAC elevation. While elevated, QuietPatch refuses to execute user-writable binaries.
- **100% plain-text, zero binaries, zero URLs:** No `.exe`/`.dll` files, no hardcoded URLs, no web downloaders, no Base64 payloads, no `Invoke-Expression`, and no telemetry.

### Automated Verification on GitHub (Live Badges)

- **Security CI (`.github/workflows/security-ci.yml`):** Every push and PR runs Microsoft **PSScriptAnalyzer**, a zero-binary check, a forbidden-pattern scan, PowerShell AST syntax parsing, and version consistency validation.
- **OpenSSF Scorecard (`.github/workflows/scorecard.yml`):** Weekly and push-triggered supply-chain security scoring published to GitHub Code Scanning and the badge above.
- **Verified Releases (`.github/workflows/release.yml`):** Tagged releases (`v*`) are built exclusively by GitHub Actions, hashed into `SHA256SUMS.txt`, and signed with **GitHub Artifact Attestations (SLSA Build Provenance)**. When `VT_API_KEY` is configured, the release ZIP is also uploaded to **VirusTotal** and linked in the release notes.

### How to Check It Yourself (Before Installing)

1. **Verify SLSA build provenance (GitHub CLI):**

```powershell
gh attestation verify QuietPatch-Windows-Universal-v1.2.0.zip --repo farshad-sadri/QuietPatch
```

2. **Verify SHA-256 checksums against `SHA256SUMS.txt`:**

```powershell
Get-FileHash .\QuietPatch-Windows-Universal-v1.2.0.zip -Algorithm SHA256
Get-FileHash .\*.ps1, .\*.cmd -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

3. **Run the 1-line PowerShell audit check** inside the extracted folder — **the output must be empty**:

```powershell
Select-String -Path *.ps1,*.cmd -Pattern 'http://|https://|Invoke-WebRequest|Invoke-RestMethod|Invoke-Expression|\biex\b|\birm\b|EncodedCommand|FromBase64String|DownloadString|DownloadFile|Net\.WebClient|Start-BitsTransfer'
```

4. **Start conservatively:** Answer **`N`** when `install.cmd` offers to create the Scheduled Task, or test non-elevated app checks first without installing OS updates:

```powershell
.\qpatch.ps1 -NoElevate -SkipWindowsUpdate
```

> **Note on Windows Authenticode code signing:** QuietPatch is MIT-licensed and its [Code Signing Policy](CODE_SIGNING_POLICY.md) and automated **SignPath.io** CI signing pipeline are already built and ready. Free **SignPath Foundation** certificates require broader public visibility and community adoption (stars, feedback, and community discussions) before approval — if you find QuietPatch useful, starring and sharing it directly helps unlock free Authenticode signing on our next application. Meanwhile, plain-text source inspection, PSScriptAnalyzer CI, OpenSSF Scorecard, `SHA256SUMS.txt`, and GitHub SLSA Attestations let you verify every byte.

---

<a id="uninstall"></a>
## 🗑️ Uninstall

Double-click **`uninstall.cmd`** (in the extracted folder or `C:\Program Files\QuietPatch`). It requests Administrator permission once, removes the `QuietPatch` Scheduled Task, cleans up the Machine `PATH` (and any legacy User `PATH`), and deletes both `C:\Program Files\QuietPatch` and `%LOCALAPPDATA%\QuietPatch`.

---

## 🔖 Versioning & Changelog

QuietPatch follows [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`). See [CHANGELOG.md](CHANGELOG.md) for the full release history.

---

## 📄 License

Released under the **[MIT License](LICENSE)** — free to use, modify, and distribute.
