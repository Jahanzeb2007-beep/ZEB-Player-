# PV11 — SAF Export, Recovery Phrase, and Database 2/3 Backup

## Included
- Android Storage Access Framework folder selection using `ACTION_OPEN_DOCUMENT_TREE`; no broad storage permission is requested.
- Native recursive copy between app files and the user-selected SAF tree using `DocumentsContract` and `ContentResolver` streams.
- Portable Vault media export now also writes `zeb_databases_2_3.zebdb` using the existing `BackupService`. That file contains encrypted Database 2 (User) and Database 3 (SQLCipher Vault), including the SQLCipher key inside its password-protected AES-GCM container. The rebuildable media library database is intentionally excluded.
- Optional recovery envelope (`vault_recovery.zebr`) protects the SQLCipher DB key and AES-256-GCM media key under a separate high-entropy recovery phrase. It is included in future portable folder exports after phrase creation.
- Recovery phrase rotation authenticates the old phrase and re-wraps the same underlying keys with a new phrase. This is recovery-credential rotation, not media re-encryption or SQLCipher key rotation.
- Recovery from an exported folder can install absent keys without silently overwriting a different key already present on the device.

## Safety and limitations
- The user must keep the recovery phrase and exported backup folder separately. Losing both the Android Keystore keys and recovery material makes the encrypted Vault unrecoverable.
- The database backup is exported as a separate encrypted file inside the portable folder. This stage does not automatically replace live databases during media restore; database restore must close all Drift handles and be performed as a dedicated restore/restart flow.
- The SAF export copies the selected backup folder into the chosen directory. Select a new or empty destination folder to avoid duplicate-name ambiguity.
- The phrase is a 64-character grouped high-entropy recovery code, not a dictionary-word BIP39 phrase.
- Phrase rotation changes only the envelope protection. It does not rotate the AES media key or SQLCipher database key.
- No Android share-sheet attachment is generated for a directory; SAF folder export is the supported portable export path.
- Build/device validation is still required. No Flutter analyze, Gradle build, APK build, or Android device test is claimed here.
