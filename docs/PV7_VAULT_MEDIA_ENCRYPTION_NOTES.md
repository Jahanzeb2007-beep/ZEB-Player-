# PV7 — Vault Media Encryption and Recovery Safety

## Implemented in this patch
- Every newly hidden video is copied and SHA-256/size verified first, then encrypted as a streaming AES-256-GCM payload before Android is asked to delete the Gallery original.
- The encrypted container uses the `ZEBV1` magic header, a fresh 96-bit random nonce, and the 128-bit GCM authentication tag. The plaintext checksum and size remain in the SQLCipher vault index for integrity verification after decryption.
- A dedicated random 256-bit media key is stored separately from the SQLCipher database key using `flutter_secure_storage` with Android Keystore-backed encrypted preferences. The key is passed to native code only for the active hide/restore operation and is not written to the vault database or media file name.
- Restore decrypts to a temporary cache file, verifies the plaintext byte count and SHA-256, publishes the verified media to `Movies/ZEB Player`, and removes the encrypted vault payload only after successful publication.
- Existing PV6 plaintext entries are integrity-checked and upgraded to AES-GCM in place on first restore. The vault database path remains stable during this migration.
- If the media key is missing, restore fails closed with a clear error instead of silently generating a replacement key.
- The encrypted private copy is created before requesting Android's delete permission/consent, so denial can remove the encrypted copy while leaving the original untouched.

## Security and compatibility notes
- AES-GCM provides confidentiality and authenticated integrity. A modified/truncated ciphertext must fail decryption/authentication; the restored plaintext is also checked against the stored size and SHA-256.
- Media is encrypted at rest inside the app-private directory. During hide and restore, plaintext exists transiently in app-private/cache storage while the operation runs; the app removes temporary plaintext after successful processing. Android flash storage wear-leveling means software cannot promise forensic erasure of old blocks.
- The media key is device/app-install scoped. Android Keystore-backed secure storage is not a portable backup. If app data or the key is lost while encrypted media remains, the media cannot be decrypted. A portable encrypted-media backup/key recovery workflow is still required before users rely on this as their only copy.
- This stage covers videos surfaced by the existing Library only; it does not add image/audio/document vault support.
- The existing database index remains SQLCipher encrypted; media encryption uses a distinct key.

## Remaining work
- Add a user-facing encrypted Vault backup/export and restore flow that safely transfers the media key or re-encrypts media under a user-held recovery secret.
- Add a startup reconciliation screen for orphan encrypted files left by process death between system consent and database commit. Do not auto-delete unknown files.
- Add explicit recovery UI for `VaultKeyMissingException` and backup restore.
- Real-device validation across Android 5–14 is still required, especially Android Keystore/secure-storage behavior on API 21–22, GCM authentication failures, large files, consent denial, process death, and low-storage conditions.

## Validation
- Source review and ZIP integrity checks only. Flutter/Dart and Android build toolchains are unavailable in this environment; no analyzer, generated-code check, Kotlin compilation, APK build, or device test is claimed.
