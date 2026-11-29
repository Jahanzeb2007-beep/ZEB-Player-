# PV8 — Vault Recovery and Integrity Repair

## Included

PV8 adds an explicit recovery scan for encrypted media files that remain in the app-private `hidden_media` directory but have lost their SQLCipher-backed index row.

1. Flutter reads the existing media key from secure storage. It never creates a replacement key during recovery.
2. Flutter passes currently indexed private paths to the Android `zeb/media` channel.
3. Android scans only `.zebenc` files not already indexed.
4. Each candidate is decrypted through AES-GCM into a temporary cache file. The GCM authentication tag must validate before a candidate is accepted.
5. Android calculates plaintext byte count and SHA-256 and returns only authenticated candidates.
6. Flutter creates a generic `Recovered video N` index row for each candidate. The old display name and original MediaStore URI cannot be reconstructed if their database row was lost.

## Safety behavior

- A missing or invalid media key stops recovery. The app does not silently generate a new key.
- Truncated files, files with an invalid GCM tag, and files that cannot be decrypted are not indexed.
- Existing indexed paths are excluded, preventing duplicate index rows on repeated scans.
- The recovery scan does not delete or overwrite source encrypted files.
- Temporary plaintext verification files are deleted in a `finally` block.

## Limitations / remaining work

- This is local orphan-file re-indexing, not a portable backup system.
- Encrypted backup export/import with a user-controlled recovery secret and a versioned manifest is not included yet.
- If Android Keystore/secure-storage data is lost and no supported backup exists, encrypted media cannot be decrypted. Do not uninstall/clear app data before making a verified backup.
- Recovery restores a generic display name; the original title and source URI are unavailable when the index row is gone.
- No Android device, Flutter SDK, or Kotlin/Gradle toolchain was available in this environment. Compilation and device behavior remain unverified.
