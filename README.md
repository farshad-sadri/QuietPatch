# QuietPatch

**English** | [فارسی (Persian)](README.fa.md)

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20%7C%20macOS%20%26%20Linux%20(Soon)-0078D6?logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen)
![Audit](https://img.shields.io/badge/source-100%25%20Plain--Text%20Scripts-10B981)

> **QuietPatch** is an open-source, single-command updater that keeps your operating system, antivirus, and installed apps patched from **official, standard sources** — quietly, safely, and with zero extra software to install.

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
| **Windows (10 / 11)** | ✅ Ready (`v1.0.0`) | Windows Update, Defender, WinGet, MS Store, Chocolatey, Scoop, WSL2, Dev Tools | [Download ZIP](https://github.com/farshad-sadri/QuietPatch/archive/refs/heads/main.zip) · [Releases](https://github.com/farshad-sadri/QuietPatch/releases) |
| **macOS (Apple Silicon & Intel)** | 🚧 Coming Soon | `softwareupdate`, Homebrew, Mac App Store (`mas`), Dev Tools | *Planned* |
| **Linux (Ubuntu / Debian / Fedora / Arch)** | 🚧 Coming Soon | `apt` / `dnf` / `pacman`, Flatpak, Snap, `fwupd`, Dev Tools | *Planned* |

---

<a id="quick-start"></a>
## 🚀 Quick Start (Windows)

1. **Download & extract** the ZIP archive anywhere (for example, your `Downloads` folder).
2. **Double-click `install.cmd`.**
   - Copies the scripts to `%LOCALAPPDATA%\QuietPatch`.
   - Unblocks the copied scripts so Windows does not block downloaded files.
   - Adds `patch-all` to your User `PATH` so you can run it from anywhere.
   - Optionally creates a **Zero-UAC** Scheduled Task named `QuietPatch` (runs daily at 3:00 AM and lets you trigger updates anytime with zero Administrator popups).
3. **Run updates** from PowerShell, Command Prompt, or **`Win + R`**:

```powershell
patch-all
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

1. **Environment Refresh & Pre-Elevation User-Space Pass:** Refreshes `PATH` from both `Machine` and `User` registry scopes. When run non-elevated (without `-NoElevate`), QuietPatch updates user-context tools (`Scoop` and `VS Code` extensions) *before* requesting Administrator privileges, storing VS Code diff output in `%LOCALAPPDATA%\QuietPatch\logs\user-tools-pending.txt` so the elevated child merges it into the final report.
2. **Single-Elevation / Zero-UAC Privilege Model:** Elevates **once** via `Start-Process -Verb RunAs` (`-ElevatedChild -SkipUserTools`) so installers do not repeatedly trigger UAC prompts. When the optional `QuietPatch` Scheduled Task is enabled (`LogonType Interactive`, `RunLevel Highest`, daily at 3:00 AM), runs execute with zero prompts.
3. **GUI App Snapshot:** Before any updater runs, `Get-RunningGuiApps` records desktop processes with `MainWindowHandle != 0` (excluding system hosts, terminals, shells, and updater binaries such as `explorer`, `powershell`, `pwsh`, `cmd`, `conhost`, `WindowsTerminal`, `UniGetUI`, `winget`, `choco`, and `msiexec`).
4. **8-Step Update Pipeline:**

| Step | Component | Underlying API / Command | Key Behavior |
| :---: | :--- | :--- | :--- |
| **1** | **Microsoft Defender** | `Update-MpSignature`, `Get-MpComputerStatus` | Compares antivirus signature version before and after update |
| **2** | **WinGet & MS Store** | `winget source update`, `winget upgrade`, `winget pin add --blocking` | Runs default and explicit `msstore` passes with live progress, blocking pins for exclusions, and per-package fallback (`--log`) if pinning fails |
| **3** | **Store Background Scan** | CIM `MDM_EnterpriseModernAppManagement_AppManagement01.UpdateScanMethod` | Triggers Windows Store's native asynchronous updater for inbox apps |
| **4** | **Chocolatey** | `choco outdated -r`, `choco pin add`, `choco upgrade all -y` | Auto-detects `choco` in `PATH`, `%LOCALAPPDATA%\UniGetUI\Chocolatey\bin\`, or `C:\ProgramData\chocolatey\bin\`; applies pins and `--except=` |
| **5** | **WSL2 Kernel** | `wsl --status`, `wsl --version`, `wsl --update` | Skipped safely when WSL is absent or not enabled |
| **6** | **Developer Tools** | `python -m pip`, `npm outdated/update -g`, `dotnet tool update --all --global`, `code --update-extensions` | Plus `scoop update` / `scoop update *` executed in user context before elevation |
| **7** | **Windows Security & OS** | Native WUA COM API (`Microsoft.Update.Session`) | Queries `IsInstalled=0 and Type='Software' and IsHidden=0`, downloads and installs each update individually with `Write-Progress`, tracks `RebootRequired`, **never forces a restart** |
| **8** | **Reopen Closed Apps** | `Get-StartApps`, `Get-AppxPackage`, `explorer.exe` | Restores desktop apps and Store apps (`shell:AppsFolder\<AppID>`) in normal non-elevated user context |

### CLI Flags Reference

| Script / Command | Flag | Description |
| :--- | :--- | :--- |
| `patch-all` | `-SkipWindowsUpdate` | Skips Step 7 (Windows OS update scan/install) for faster app-only sweeps |
| `patch-all` | `-IncludeUnknown` | Passes `--include-unknown` to `winget upgrade` (exclusions still enforced) |
| `patch-all` | `-NoPause` *(alias: `-AutoClose`)* | Exits immediately when finished without waiting for Enter |
| `patch-all` | `-NoElevate` | Runs without requesting Administrator privileges (skips Windows Update) |
| `patch-all` | `-Version` | Prints the installed QuietPatch version (`QuietPatch v1.0.0`) and exits |
| `install.ps1` | `-SkipTask` | Installs files and updates `PATH` without prompting for the Scheduled Task |
| `install.ps1` | `-NoPause` | Closes automatically after installation finishes |
| `uninstall.ps1` | `-NoPause` | Closes automatically after uninstallation finishes |

### Exclusions Engine (`exclusions.txt`)

- Reads non-empty, non-comment (`#`) lines from `exclusions.txt` next to `patch-all.ps1` and escapes them into a case-insensitive regex matched against both package **Name** and **ID**.
- Applies blocking pins in WinGet (`winget pin add --id <id> --blocking`) and Chocolatey (`choco pin add -n="<id>"` plus `--except=...`).
- If a WinGet pin fails, QuietPatch switches automatically to upgrading only non-excluded packages one by one so excluded apps are never touched.
- `install.ps1` preserves any existing `%LOCALAPPDATA%\QuietPatch\exclusions.txt` on reinstall or upgrade.

### Logging & Retention

- Logs are saved to `%LOCALAPPDATA%\QuietPatch\logs\quietpatch-YYYYMMDD-HHMMSS.log` (and `winget-YYYYMMDD-HHMMSS.log` when single-package WinGet fallback logging runs).
- Deliberately avoids `Start-Transcript` so native WinGet and Chocolatey live download progress bars render properly.
- Uses structured diff tags: `[PENDING]`, `[UPDATED]`, `[NOT UPDATED]`, `[EXCLUDED]`, `[PINNED]`, and `[FAILED]`, followed by a formatted summary table and a reboot notice whenever `RebootRequired` is set.
- Automatically keeps the **40 most recent** `.log` files and prunes older ones.

### File Layout & Compatibility

| File | Purpose |
| :--- | :--- |
| `install.cmd` / `install.ps1` | User-scoped installer, `Unblock-File`, `PATH` registration, optional `QuietPatch` Scheduled Task |
| `patch-all.cmd` / `patch-all.ps1` | Main 8-step updater engine, progress display, exclusions, diff logger, app restorer |
| `uninstall.cmd` / `uninstall.ps1` | Removes Scheduled Task, `PATH` entry, and `%LOCALAPPDATA%\QuietPatch` |
| `exclusions.txt` | User-editable package exclusion list |
| `VERSION` / `CHANGELOG.md` | Current release number (`1.0.0`) and Keep a Changelog history |

- **OS:** Windows 10 or Windows 11
- **Shell:** Windows PowerShell 5.1+ (built into Windows)
- **Dependencies:** None — missing optional tools (`choco`, `wsl`, `scoop`, `python`, `npm`, `dotnet`, `code`) are skipped safely.

---

<a id="security"></a>
## 🔒 Security & How to Verify

### Why QuietPatch Is Safe by Design

- **100% plain-text scripts:** Contains zero compiled `.exe` or `.dll` binaries — every line that runs on your computer is readable before you run it.
- **Zero hardcoded URLs & zero telemetry:** QuietPatch contacts no custom servers and collects no analytics; it only invokes official OS APIs and package managers already on your system.
- **Zero obfuscation or remote execution:** No Base64 payloads, no `Invoke-Expression`, and no `Invoke-WebRequest` downloads.
- **Least-privilege design:** User-space tools (`Scoop`, `VS Code` extensions) run before elevation, and closed GUI apps reopen via `explorer.exe` as your normal desktop user — never as Administrator.
- **Transparent & fully reversible:** Every run writes a full local log, and `uninstall.cmd` removes the Scheduled Task, `PATH` entry, and installed files completely.

### How to Check It Yourself (Before Installing)

1. **Read the source directly:** Open `install.ps1` (~104 lines), `uninstall.ps1` (~55 lines), and `patch-all.ps1` in Notepad or VS Code. Everything is straightforward, readable PowerShell.
2. **Run a 1-line PowerShell audit check** inside the extracted folder. It checks all `.ps1` and `.cmd` files for hardcoded URLs, web downloaders, or obfuscated execution — **the output must be empty**:

```powershell
Select-String -Path *.ps1,*.cmd -Pattern 'http://|https://|Invoke-WebRequest|Invoke-RestMethod|Invoke-Expression|\biex\b|\birm\b|EncodedCommand|FromBase64String|DownloadString|DownloadFile'
```

3. **Scan & verify checksums:** Right-click the folder and choose **Scan with Microsoft Defender**, optionally upload any `.ps1`/`.cmd` file to [VirusTotal](https://www.virustotal.com/), and compute SHA-256 hashes if you want to record or compare files:

```powershell
Get-FileHash *.ps1,*.cmd -Algorithm SHA256
```

4. **Start conservatively:** Answer **`N`** when `install.cmd` offers to create the Scheduled Task, or test non-elevated app checks first without installing OS updates:

```powershell
.\patch-all.ps1 -NoElevate -SkipWindowsUpdate
```

> **Note on Windows SmartScreen / downloaded-file warnings:** Because QuietPatch is a free community script without a commercial EV code-signing certificate, Windows may mark downloaded `.ps1`/`.cmd` files as coming from the internet. `install.ps1` calls `Unblock-File` **only** on its own copied files inside `%LOCALAPPDATA%\QuietPatch` after copying them — never system-wide.

---

<a id="uninstall"></a>
## 🗑️ Uninstall

Double-click **`uninstall.cmd`** (in the extracted folder or `%LOCALAPPDATA%\QuietPatch`). It removes the `QuietPatch` Scheduled Task, cleans up your User `PATH`, and deletes `%LOCALAPPDATA%\QuietPatch`.

---

## 🔖 Versioning & Changelog

QuietPatch follows [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`). See [CHANGELOG.md](CHANGELOG.md) for the full release history.

---

## 📄 License

Released under the [MIT License](LICENSE).
