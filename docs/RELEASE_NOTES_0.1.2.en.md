# Lemon Serial Monitor 0.1.2 Release Notes

[简体中文](RELEASE_NOTES_0.1.2.md) | [English](RELEASE_NOTES_0.1.2.en.md)

Version 0.1.2 fixes the `Unsupported Desktop build` installation error on Windows 11 x64. If you use Windows 11 25H2 (build 26200) or 26H1 (build 28000), download this release's installer. Older installers still reject these builds.

## What Changed

- Setup now uses the Windows 10 minimum build of 10240 for desktop systems when resolving installation directories and validating the installation manifest. It no longer checks desktop builds against a fixed list. Windows Server checks still accept only known builds of 2019, 2022, and 2025.
- After you accept the Local Test Certificate Notice, the new **Installation Environment Check** page checks the Windows version, native x64 architecture, administrator privileges, Windows PowerShell, and Secure Boot status. You can view guidance, open Windows **System Information** to verify the status, or repeat the check. The check never restarts your computer.
- The download buttons at the top of both READMEs now point directly to the latest Windows x64 installer. The release notes and SHA-256 checksums are available alongside them.

## Verification Scope

Automated installer tests confirmed that 26200 and 28000 pass the build check and that the installation manifest preserves 28000. Driver installation, restart, capture from a real serial device, and uninstall still need verification on physical systems running these two versions.

The existing physical Windows 11 and automated Windows Server results come from 0.1.0. Hosted tests for Windows Server 2022/2025 did not load the kernel driver. Server Core tests covered only component layout, and the self-hosted Server 2019 job did not run. This release adds no end-to-end Server validation.

## Release Assets

1. `LemonSerialMonitor-Setup-x64.exe`
2. `LemonSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

`SHA256SUMS.txt` covers the other five assets. Verify the installer's SHA-256 against the manifest from the same release before running Setup. The software uses the [MIT License](../LICENSE). This release includes the existing 0.1.1 Chinese user manual.

## Installation and Upgrade

**Secure Boot still blocks the locally test-signed driver.** Setup stops if Secure Boot is enabled or its status cannot be confirmed. The installer cannot turn off Secure Boot with a click in Windows and leaves BitLocker settings unchanged. Changing Secure Boot settings can trigger BitLocker recovery. We recommend keeping Secure Boot enabled even if that prevents installation.

Setup requires Windows x64 and administrator privileges. The build generates a local test certificate with a non-exportable private key on a temporary GitHub Actions Windows runner. The driver and installer use this certificate and have no Microsoft production signature or RFC 3161 public timestamp. Windows may show “Unknown publisher” on first launch. With your consent, Setup imports the public certificate. It enables `TESTSIGNING` and prompts for a restart when required. Setup stops if organizational policy prohibits test signing.

If you already have an older version installed, stop monitoring and back up any data you need outside the directories managed by the software. Full uninstall permanently deletes sessions, exports, settings, logs, caches, and AI state. Use the old version's uninstaller, restart if prompted, and wait for cleanup to finish before installing 0.1.2. This release does not support in-place upgrades.
