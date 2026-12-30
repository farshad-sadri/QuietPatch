# Code Signing Policy

Free code signing provided by [SignPath.io](https://signpath.io/), certificate by [SignPath Foundation](https://signpath.org/).

> **Current status:** This policy and the automated GitHub Actions signing pipeline (`.github/workflows/release.yml` and `.github/signpath/artifact-configuration.xml`) are complete and ready. Free **SignPath Foundation** certificates require established public visibility and community adoption (GitHub stars, independent community discussions, and sustained usage) before approval — signing activates automatically as soon as QuietPatch meets those criteria and is approved on reapplication. Releases published beforehand remain verifiable byte-for-byte via plain-text inspection, `SHA256SUMS.txt`, and GitHub SLSA Artifact Attestations.

## Project & License Scope

- **Project:** QuietPatch
- **Repository:** <https://github.com/farshad-sadri/QuietPatch>
- **Website:** <https://farshad-sadri.github.io/QuietPatch/>
- **License:** OSI-approved [MIT License](LICENSE) (no proprietary components, no commercial dual-licensing)

QuietPatch is actively maintained, contains zero compiled binaries in its repository, and ships only plain-text Windows scripts built transparently from public source code.

## Team Roles and Responsibilities

- **Authors / Committers:** `@farshad-sadri` (external contributors may submit changes exclusively through Pull Requests)
- **Reviewers:** `@farshad-sadri` (all external Pull Requests require code review and passing Security CI checks before merging into `main`)
- **Approvers:** `@farshad-sadri` (manually reviews and approves release signing requests in SignPath.io before a release certificate signature is issued)

### Account Security

- Multi-Factor Authentication (MFA) is required for GitHub and SignPath.io accounts with commit, review, or signing-approval privileges.
- All GitHub Actions workflows use commit-SHA-pinned actions and least-privilege `permissions`.

## Scope of Signed Artifacts

Release archives (`QuietPatch-Windows-Universal-v<version>.zip`) contain the following files:

- **Authenticode-signed (PowerShell script signatures):**
  - `install.ps1`
  - `qpatch.ps1`
  - `uninstall.ps1`
- **Covered by `SHA256SUMS.txt` and SLSA Build Provenance (not Authenticode-signable formats):**
  - `install.cmd`, `qpatch.cmd`, `uninstall.cmd`
  - `exclusions.txt`, `VERSION`, `LICENSE`

### Trusted Build Pipeline

- Only official release artifacts built from tagged commits (`refs/tags/v*`) on GitHub-hosted runners via [`.github/workflows/release.yml`](.github/workflows/release.yml) using [`.github/signpath/artifact-configuration.xml`](.github/signpath/artifact-configuration.xml) are submitted for release signing.
- Every release build must pass PSScriptAnalyzer, zero-binary enforcement, forbidden-pattern scanning, and version consistency validation before signing.
- Scripts or archives built locally on developer machines are **never** submitted for signing.

## Privacy Policy

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it.

QuietPatch collects zero telemetry, contains no analytics or tracking, and requires no accounts. During automated CI release builds, only build provenance metadata and the release PowerShell scripts (`install.ps1`, `qpatch.ps1`, `uninstall.ps1`) are transmitted to SignPath.io for code signing. See the full [Privacy Policy](PRIVACY.md) for details.

## How to Verify Signed Releases

1. **Verify Authenticode signatures (PowerShell):**

   ```powershell
   Get-AuthenticodeSignature .\install.ps1, .\qpatch.ps1, .\uninstall.ps1 |
       Format-Table Path, Status, @{ Name = 'Signer'; Expression = { $_.SignerCertificate.Subject } } -AutoSize
   ```

   For releases signed through SignPath Foundation, `Status` must be `Valid` and `Signer` must contain `SignPath Foundation`.

2. **Verify via Windows Explorer:**
   Right-click any signed `.ps1` file, choose **Properties**, and inspect the **Digital Signatures** tab.

3. **Verify checksums and SLSA build provenance:**
   Compare hashes against `SHA256SUMS.txt` and run:

   ```powershell
   gh attestation verify QuietPatch-Windows-Universal-v<version>.zip --repo farshad-sadri/QuietPatch
   ```

For general security architecture details and vulnerability reporting, see [SECURITY.md](SECURITY.md).
