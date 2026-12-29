# Privacy Policy

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it.

## 1. Zero Data Collection (QuietPatch Scripts)

- QuietPatch (`install.ps1`, `qpatch.ps1`, `uninstall.ps1`, and `.cmd` wrappers) collects **no** personal data, usage analytics, crash reports, hardware identifiers, or telemetry.
- QuietPatch requires **no** accounts, sign-ins, or API keys.
- All scripts execute strictly locally on your computer.

## 2. Network Connections Initiated Only on User Request

When you run `qpatch` (or explicitly opt into the optional local `QuietPatch` Scheduled Task), QuietPatch only invokes native operating-system and official package-manager updaters already installed on your machine so those tools can check for and install official updates:

- Windows Update (native WUA COM API)
- Microsoft Defender (`Update-MpSignature`)
- Microsoft Store background scan (CIM `UpdateScanMethod`)
- WinGet (`winget.exe`)
- Optional tools, only if already installed by the user: Chocolatey, Scoop, WSL2, `pip`, `npm`, `.NET` global tools, and VS Code extensions

Each tool communicates directly with its own official upstream service under its respective privacy policy. QuietPatch itself contains zero hardcoded URLs or web downloaders.

When a user chooses the optional one-line terminal installer from the README or website, it downloads release assets (`QuietPatch-Windows-Universal-*.zip` and `SHA256SUMS.txt`) exclusively from GitHub Releases (`github.com/farshad-sadri/QuietPatch`).

## 3. Local Logs & Configuration

- User configuration (`%LOCALAPPDATA%\QuietPatch\exclusions.txt`) and update logs (`%LOCALAPPDATA%\QuietPatch\logs\`) remain strictly on your local device.
- QuietPatch never uploads, syncs, or transmits these files anywhere.

## 4. Project Website (`farshad-sadri.github.io/QuietPatch`)

- Hosted on GitHub Pages with **no** cookies, **no** analytics, and **no** third-party tracking scripts.
- Uses browser `localStorage` solely to remember your selected language (`EN`/`FA`) and theme preference (`system`/`light`/`dark`).
- Queries the public GitHub Releases API to display the latest release version and download link.

## 5. CI Build & Code Signing

- Official releases are built automatically by GitHub Actions from public source code.
- When SignPath.io code signing is active, only public build provenance metadata and the release PowerShell scripts (`install.ps1`, `qpatch.ps1`, `uninstall.ps1`) are transmitted to SignPath.io for Authenticode signing. No end-user data is ever involved.

## 6. Contact

If you have questions about this Privacy Policy, please open an issue on [GitHub](https://github.com/farshad-sadri/QuietPatch/issues). For security-related reports, use [GitHub Private Vulnerability Reporting](https://github.com/farshad-sadri/QuietPatch/security/advisories/new).
