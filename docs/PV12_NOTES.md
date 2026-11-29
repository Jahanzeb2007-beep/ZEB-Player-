# PV12 Notes — Biometric Bridge and Security Settings

## Scope

PV12 changes only these project files:

- `android_overrides/app/src/main/kotlin/com/zeb/player/MainActivity.kt`
- `android_overrides/app/src/main/AndroidManifest.xml`
- `lib/features/vault/vault_media_screen.dart`
- `lib/features/settings/settings_screen.dart`
- `PROGRESS.md`
- `docs/PV12_NOTES.md`

`lib/features/security/biometric_vault_auth.dart` and
`lib/features/security/change_pin_screen.dart` are intentionally unchanged.

## Native biometric channel

`MainActivity.configureFlutterEngine` registers `zeb/biometric`:

| Dart method | Native result |
| --- | --- |
| `isAvailable` | `Boolean` |
| `authenticate` | `Boolean` |

Unsupported methods return `notImplemented`.

Platform behavior:

- API 28+: platform `android.hardware.biometrics.BiometricPrompt`.
- API 23–27: `FingerprintManager` with a small native dialog and the fallback action `Use PIN instead`.
- API 21–22: unavailable (`false`); the code does not call biometric APIs.
- API 29+: availability is checked with platform `BiometricManager.canAuthenticate()`.
- API 28 and API 23–27: availability is checked for fingerprint hardware and at least one enrolled fingerprint.

The activity stores one pending result at a time. A second simultaneous `authenticate`
call returns `false`. Completion clears the pending result before cancelling the
native signal or dismissing the legacy dialog, preventing a cancellation callback
from completing the same result twice. The pending result is answered `false` on
`onPause`, `onStop`, and `onDestroy`.

The platform biometric prompt's negative button and the legacy fingerprint dialog's
negative action both use the exact text `Use PIN instead`.

## Manifest permissions

`USE_BIOMETRIC` was already present and remains present for API 28+.

PV12 adds:

```xml
<uses-permission
    android:name="android.permission.USE_FINGERPRINT"
    android:maxSdkVersion="27" />
```

This is limited to API 23–27. Android documents `USE_FINGERPRINT` as introduced
in API 23 and deprecated in API 28, where apps should use `USE_BIOMETRIC`.
The legacy `FingerprintManager` implementation targets API 23–27, so the capped
declaration is included for that path. API 21–22 do not receive/use it.

No new runtime permission is requested. Both biometric manifest permissions are
normal permissions; the app only checks the device's enrolled biometric state
and delegates matching to Android. The app does not read or store biometric
templates or raw biometric data.

Reference: Android Developers, `Manifest.permission`:
https://developer.android.com/reference/android/Manifest.permission

## Settings wiring

Settings > Security now contains:

- Existing App Lock tile (unchanged).
- Biometric Vault Unlock toggle, displayed only after native `isAvailable` returns
  true.
- Change PIN row.

Enabling biometric unlock first calls the existing `VaultAccess.unlock` PIN gate.
Only after that succeeds does it call `BiometricVaultAuth.enable()`, which performs
the system biometric enrollment/authentication confirmation and stores the enabled
preference. Disabling calls `BiometricVaultAuth.disable()`.

Change PIN first passes `VaultAccess.unlock`, then opens the existing
`ChangePinScreen` using `VaultAuth` for that unlocked database.

The player Child Lock flow in `player_screen.dart` and the Settings screen's existing
Vault authorization gate were not modified. App Lock remains wired through the
existing `AppLockSettingsTile` and `AppLockGuard`.

## Vault text fix

The Android folder picker sentence now uses the typographic apostrophe in
`Android’s folder picker`, avoiding an unescaped apostrophe inside the Dart
single-quoted string. The rest of the file was manually scanned for quote and
delimiter balance.

## Review performed

- Checked the entire changed `vault_media_screen.dart` for quoted-string,
  bracket/parenthesis/brace balance, imports, and statement terminators.
- Checked `settings_screen.dart` imports against the project paths and checked
  the Change PIN and biometric class/method names against their attached source.
- Checked `MainActivity.kt` imports, API guards, method-channel name and method
  names, callback result types, and lifecycle cancellation paths.
- Confirmed the native channel is `zeb/biometric` and the Dart channel remains
  `zeb/biometric`; method names are exactly `isAvailable` and `authenticate`.
- Confirmed `biometric_vault_auth.dart` was not modified.
- Confirmed the manifest retains `USE_BIOMETRIC` and caps `USE_FINGERPRINT` at
  API 27.
- Confirmed existing media, system, native-engine, remote, SAF, vault encryption,
  hide/unhide, verification, and orphan recovery code remains in `MainActivity.kt`.
- Confirmed the player Child Lock and App Lock source files were not modified.

## Not run

This environment does not have the project's Flutter/Dart and Android build
toolchains available. No `flutter analyze`, Dart formatter, Kotlin/Gradle compile,
APK build, emulator test, or physical-device test is claimed. Source review cannot
replace those build and device checks.
