# QuietPatch

**English** | [فارسی (Persian)](README.fa.md)

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen)
![Status](https://img.shields.io/badge/mode-Unattended%20%2F%20Zero--UAC-orange)

Keeping Windows safe usually means clicking through endless update popups, pressing **"Yes"** on Administrator prompts ten times in a row, and babysitting slow installers.

**QuietPatch** fixes that. You run **one simple command** (or let it run quietly every night at 3:00 AM), walk away, and come back to a fully updated computer with a clear report of what changed.

No extra programs to install. Built purely with tools already inside Windows.

---

## ✨ What Gets Updated

| Step | Component | What It Does |
| :---: | :--- | :--- |
| 🛡️ | **Microsoft Defender** | Grabs the latest antivirus definitions right away |
| 📦 | **WinGet & Microsoft Store Apps** | Updates your desktop and Store apps with live download progress |
| 🔄 | **Store Background Scan** | Nudges the built-in Windows Store updater for inbox apps |
| 🍫 | **Chocolatey Packages** | Updates Chocolatey packages if you have Chocolatey installed |
| 🐧 | **WSL2 Kernel** | Keeps the Linux subsystem up to date (only if WSL is enabled) |
| 🧰 | **Developer Tools** | Updates `pip`, global `npm` packages, `.NET` tools, and `VS Code` extensions (only if installed) |
| 🪟 | **Windows Security & OS Updates** | Finds, downloads, and installs Windows updates **without forcing a restart** |
| 🚀 | **Reopen Closed Apps** | Automatically reopens any apps that installers closed while updating |

---

## 🚀 Quick Start (3 Easy Steps)

1. **Download** this folder (or ZIP file) and **extract** it anywhere (for example, your Downloads folder).
2. **Double-click `install.cmd`.**
   - Copies the tool safely to `%LOCALAPPDATA%\QuietPatch`.
   - Unblocks the scripts so Windows won't complain about downloaded files.
   - Adds the `patch-all` command so you can run it from anywhere.
   - Asks if you want to turn on **Zero-UAC mode** (creates a Windows Scheduled Task named `QuietPatch` that runs daily at 3:00 AM and lets you run updates anytime with **zero** Administrator popups).
3. **Done!** Open a new **PowerShell**, **Command Prompt**, or press **`Win + R`** and run:

```powershell
patch-all
```

If you said **Y** to Zero-UAC mode during setup, run this instead to skip even the single Administrator prompt:

```powershell
schtasks /run /tn "QuietPatch"
```

---

## ⚙️ Handy Options

You can pass flags to `patch-all` whenever you want:

```powershell
# Fast mode: update apps & Defender only, skip Windows Update
patch-all -SkipWindowsUpdate

# Close the window automatically when finished (don't wait for Enter)
patch-all -NoPause

# Include WinGet apps whose current version is shown as "Unknown"
patch-all -IncludeUnknown

# Show the installed QuietPatch version
patch-all -Version
```

---

## 🚫 Skipping Apps You Don't Want Updated

Need to keep an older version of a specific app (like Photoshop or ACDSee)?

Open:

```text
%LOCALAPPDATA%\QuietPatch\exclusions.txt
```

Add one app name or ID per line (lines starting with `#` are ignored):

```text
# Example:
ACDSee
Adobe
```

The updater will automatically **pin** matching WinGet and Chocolatey packages so they stay untouched.

---

## 📋 Detailed Logs

Every run saves a timestamped log inside:

```text
%LOCALAPPDATA%\QuietPatch\logs\
```

Each log clearly shows:
- Exactly which apps or updates were **UPDATED** (`old version -> new version`)
- Any items that were **NOT UPDATED** or **EXCLUDED**
- Clear **"Already up to date"** messages when nothing needed updating
- Whether Windows needs a **reboot** to finish installing OS updates

The 40 most recent log files are kept automatically.

---

## 🗑️ Uninstall

Double-click **`uninstall.cmd`** (inside the extracted folder or `%LOCALAPPDATA%\QuietPatch`). It removes the Scheduled Task, cleans up your `PATH`, and deletes the installed files.

---

## 🔖 Versioning & Changelog

QuietPatch follows [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`). See [CHANGELOG.md](CHANGELOG.md) for the full release history.

---

## 🤝 Requirements & Compatibility

- **OS:** Windows 10 or Windows 11
- **Shell:** Windows PowerShell 5.1+ (built into Windows)
- **Zero third-party dependencies:** Only uses tools that exist on your PC (missing tools like Chocolatey, WSL, `npm`, or VS Code are safely skipped).

---

## 📄 License

Released under the [MIT License](LICENSE).
