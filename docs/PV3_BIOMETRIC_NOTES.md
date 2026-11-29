# PV3 - Biometric Vault unlock

## Behavior
- The owner first proves the Vault PIN. The app then offers optional biometric enrollment if Android reports an enrolled biometric.
- Enrollment is accepted only after the Android biometric authentication prompt succeeds.
- On later visits, an explicit biometric button appears on the PIN gate. A successful biometric unlock opens the same Vault route as a correct PIN.
- PIN and Recovery Key remain available as fallback methods. Biometric unlock is disabled automatically when no enrolled biometric is reported by Android.

## Android compatibility
- Android 5.x (API 21-22): no supported platform biometric API; use PIN.
- Android 6-8.1 (API 23-27): FingerprintManager; fingerprint only.
- Android 9 (API 28): platform BiometricPrompt; availability check is fingerprint-based on this API level.
- Android 10+ (API 29+): platform BiometricManager availability check and BiometricPrompt.

No runtime permission dialog is required for USE_BIOMETRIC / USE_FINGERPRINT. No biometric templates are read or stored. The app stores only a local opt-in preference. The encrypted Vault database and its key protection remain separate security layers.

## Files
- `lib/features/security/biometric_vault_auth.dart`
- `lib/features/security/pin_gate.dart`
- `lib/features/security/security_labels.dart`
- `android_overrides/app/src/main/kotlin/com/zeb/player/MainActivity.kt`
- `android_overrides/app/src/main/AndroidManifest.xml`

## Verification limitation
The Dart/Flutter and Android toolchains were not available in this work environment. Static inspection was performed, but `flutter pub get`, `flutter analyze`, unit tests, and an Android build/device test have not been run. Device-specific biometric behavior still needs testing on Android 6+, Android 9+, and a device without enrolled biometrics.
