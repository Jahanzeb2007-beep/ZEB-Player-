# PV6 — Hide / Unhide Videos

## Delivered in this patch
- Adds a lock action to each video in the Library. The existing Vault PIN/biometric gate is required before a hide or vault view.
- Copies a selected video into `filesDir/hidden_media/` (the app-private sandbox), calculates SHA-256 while copying, then rereads the private copy and checks both byte count and SHA-256 before asking Android to remove the Gallery entry.
- Adds a Private Vault list backed by the existing SQLCipher `VaultItems` table. It stores the source content URI, private path, display name, size and checksum.
- Restore checks the private file's recorded size and SHA-256 before publishing it to `Movies/ZEB Player`. The vault row and private file are removed only after the restore succeeds.
- If copy verification or source deletion/permission confirmation fails, the temporary private copy is deleted and the original is left in place.
- If the encrypted database insert fails after the native hide transaction, the service attempts to restore the file to Gallery instead of silently leaving it unindexed.

## Android version handling
- Android 5–9 (API 21–28): declares `WRITE_EXTERNAL_STORAGE` with `maxSdkVersion="28"`; API 23–28 requests it at runtime before deleting the MediaStore item. API 21–22 uses the install-time grant.
- Android 10 (API 29): attempts the MediaStore delete; when Android raises `RecoverableSecurityException`, displays its system consent UI. Denial rolls back the private copy.
- Android 11+ (API 30+): uses `MediaStore.createDeleteRequest()` and waits for the system confirmation result. The source row is checked again before reporting success.
- No MANAGE_EXTERNAL_STORAGE / All-files access is requested.

## Important limits / review points
- This stage currently handles videos exposed by the app's video Library, not audio, images, folders, or arbitrary document providers.
- Media bytes are in Android app-private internal storage and are not visible to ordinary Gallery apps or other sandboxed apps. **The media payload itself is not individually encrypted in PV6**; only the vault metadata database is SQLCipher-encrypted. Do not describe this as encrypted-file storage. A later encryption-at-rest stage should add streaming AES-GCM with an Android Keystore key and migration/backup handling.
- Uninstalling or clearing app data removes app-private media. Export/backup of hidden media is not implemented here.
- The restored copy is placed in `Movies/ZEB Player`; the original directory is not recreated. The stored original URI is retained as provenance, not a guaranteed restore destination.
- Android may delay Gallery refresh. A confirmed MediaStore deletion can take a short time to disappear from third-party gallery caches.
- Process death during the Android consent sheet can leave an orphan private copy; a future recovery scan should reconcile unindexed files in `hidden_media/`.

## Validation
- Source-level checks and ZIP integrity only. Flutter/Dart and Android Gradle build tools are unavailable in this environment, so `flutter analyze`, code generation, Kotlin compilation, unit tests, APK build, and device tests were not run.
- Real-device testing is still required on API 21/23/28/29/30/33+ for permission denial, system consent denial/approval, large videos, restore, and Gallery refresh.
