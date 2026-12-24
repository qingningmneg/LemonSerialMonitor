# Lemon Serial Monitor 0.1.3 Release Notes

[简体中文](RELEASE_NOTES_0.1.3.md) | [English](RELEASE_NOTES_0.1.3.en.md)

Version 0.1.3 fixes an issue where Windows Settings could not access `unins000.exe` before requesting administrator privileges. This fix applies to installations made with 0.1.3. Existing installations still use their original uninstaller.

## What Changed

- The uninstaller now lives in `%ProgramFiles%\LemonSerialMonitor Uninstall`. When you select **Uninstall** in **Settings → Apps → Installed apps**, Windows can read the executable before requesting administrator privileges.
- Installation records, cleanup scripts, and the uninstall helper remain in a protected directory. Users can leave directory permissions unchanged.
- Windows may still be using files such as `clrjit.dll` after the background service stops. The uninstaller waits briefly and retries. If it confirms that a file is still in use, it schedules cleanup at startup and requests a restart.
- When cleanup fails, the wizard displays the error returned by the cleanup script and the location of its report.

## Upgrading from 0.1.0–0.1.2

**Stop monitoring and back up any data you need outside the application’s directories.** A full uninstall permanently deletes sessions, exports, settings, logs, caches, and AI state. This release does not support in-place upgrades.

If Windows Settings cannot access `%ProgramData%\LemonSerialMonitor\Installer\unins000.exe`, right-click **Windows PowerShell** and select **Run as administrator**. Run the following command in the elevated window.

```powershell
& "$env:ProgramData\LemonSerialMonitor\Installer\unins000.exe"
```

Read the deletion warning in the old uninstall wizard and check your backup before proceeding. If the old version reports a failed uninstall and the report mentions denied access to `clrjit.dll`, close the error dialog, wait a few seconds and retry the command once. If cleanup still fails, keep the installation directory and logs for diagnosis. Do not manually remove the driver or installation records.

If prompted, save your work, restart Windows and let cleanup finish before installing 0.1.3.

## Installation Requirements and Verification Scope

Setup requires Windows x64 and administrator privileges. The driver and installer use a local test certificate and have no Microsoft production signature or RFC 3161 public timestamp. With your consent, Setup imports the public certificate. It enables `TESTSIGNING` and prompts for a restart when required.

Setup still stops if Secure Boot is enabled or its status cannot be confirmed. Setup leaves Secure Boot and BitLocker settings unchanged. This release adds no new driver validation on physical Windows 11 25H2, 26H1, or Windows Server systems.

## Release Assets

1. `LemonSerialMonitor-Setup-x64.exe`
2. `LemonSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

`SHA256SUMS.txt` covers the other five assets. Verify the installer's SHA-256 against the manifest from the same release before running Setup. The software uses the [MIT License](../LICENSE). This release includes the existing 0.1.1 Chinese user manual.
