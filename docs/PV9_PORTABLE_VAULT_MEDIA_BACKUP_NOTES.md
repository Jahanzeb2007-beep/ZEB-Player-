# PV9 — Portable Encrypted Vault Media Backup

## Included

- `VaultMediaBackupService` exports the existing encrypted `.zebenc` media payloads into a portable folder, copying each payload as a file (not loading large videos into memory).
- The folder contains `payloads/` and `manifest.zebvm`.
- Payloads remain AES-256-GCM encrypted with the Vault media key. The manifest contains the media key and index metadata, protected by PBKDF2-HMAC-SHA256 (250,000 iterations by default) and AES-256-GCM using a random 16-byte salt and authenticated encryption nonce/tag.
- The backup password must be at least 12 characters. The password is never stored.
- Export verifies every source payload through the native decrypt-and-SHA-256 check before copying it.
- Restore authenticates every payload before installing the key, copying payloads into private storage, or inserting index rows.
- A device key is installed only if absent or byte-for-byte identical. A different existing key is never overwritten; merging independent Vault keyspaces is intentionally refused.
- Import uses new private filenames and adds rows transactionally. Repeated import skips matching records.
- Existing `BackupService` remains responsible for Database 2/3 backup. PV9 media backup is a separate folder and must be kept together with its `manifest.zebvm` and all files in `payloads/`.

## Use / integration

`VaultMediaBackupService.exportBackup(destinationDirectory, vaultDatabase, password)` and `restoreBackup(backupDirectory, vaultDatabase, password)` are service APIs. The caller must provide a user-selected destination/backup directory and collect the password securely. Do not hardcode the password or place it in logs. Keep a copy on trusted external storage; app-private storage alone is not a portable backup.

## Safety and limitations

- This patch supplies the backup/restore service API, not a finished file-picker/password UI. The existing app does not currently provide a destination-folder picker for this service.
- Media payloads are copied without re-encrypting them; only the manifest/key envelope is password-encrypted. Anyone who obtains the folder but not the password cannot recover the media key from the manifest, but should still protect the folder as sensitive data.
- A backup folder is valid only when the manifest and every payload file remain together and unmodified.
- Restoring into a device that already has a different media key is blocked. Export that device's media separately; automatic key merging is not supported.
- This is a media-only backup. Use the existing `BackupService` separately for the user/vault database backup. Restoring the database backup and media backup together is the safest migration sequence.
- Export currently verifies every item sequentially and restore stages copies in app-private storage. Large collections require sufficient free storage and time.
- No Flutter/Dart SDK or Android build/device environment was available here. Source-level checks only; compilation and real-device tests remain required, including Android 5–14 and large-file cases.
