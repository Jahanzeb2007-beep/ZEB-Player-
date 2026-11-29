# PV10 — Portable Vault Backup / Restore UI

## Delivered
- Added Vault app-bar menu actions to create a password-protected media backup and restore an existing backup.
- Backup password must be at least 12 characters and is confirmed before export.
- Restore prompts for the backup password and lists only folders containing `manifest.zebvm`.
- Export/restore use the PV9 `VaultMediaBackupService`; media payloads remain AES-256-GCM encrypted and are verified before import.
- Backups are written under the app-specific external-storage directory in `ZEBVaultBackups/`.
- The completion dialog displays the exact folder path and warns that app-specific files can be removed on uninstall.
- Existing media key is never overwritten by a different backup key. The PV9 service installs a backup key only if no key exists or the existing key matches.

## Important limitations
- This stage does not include Android's Storage Access Framework folder picker or a share/export sheet. On Android 11+, many file managers restrict access to `Android/data`; therefore users may need a PC, a supported file manager, or an explicit SAF transfer implementation to copy the backup folder to/from another device.
- Restore currently discovers folders only inside this app's `ZEBVaultBackups` directory. Copy the complete backup folder there before selecting Restore.
- The media backup does not include SQLCipher database files (Databases 2/3), owner profile, PIN/recovery metadata, or app settings. Those remain separate from `VaultMediaBackupService`.
- No standalone recovery-key rotation or printable recovery phrase is introduced. The backup password is required to decrypt the manifest and recover the media key.
- Never uninstall/clear app data until the backup folder has been copied elsewhere and a restore has been tested.

## Validation
- Source-level review and ZIP integrity check only.
- Flutter analyze/format, generated Drift checks, Kotlin/Gradle compile, APK build, and Android device tests were not run because the Flutter/Dart/Android build toolchains are unavailable in this environment.
