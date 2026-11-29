# ZEB Player Vault PV2 patch

This patch contains the Recovery Key-based Forgot PIN flow and a reusable Change PIN screen.

## Included
- Forgot PIN route wired into the existing PIN gate.
- Recovery Key verification before replacing the PIN; vault contents are not deleted.
- Successful recovery clears the persisted PIN-attempt counter and active lock.
- Reusable Change PIN screen requiring the current PIN and matching new PIN confirmation.
- PIN lockout schedule: failure 5 = 5 minutes, failure 6 = 15 minutes, failure 7 = 30 minutes, failure 8+ = 60 minutes.
- Updated unit-test expectations for the lockout schedule.

## Not included / not verified
- Change PIN is not yet surfaced by a Settings menu item; call `ChangePinScreen.open(...)` from the future Vault security settings screen.
- Recovery Key rotation/re-display after a reset is not implemented; the existing key remains valid.
- Biometric unlock, App Lock, Child Lock, protected settings, real file hide/unhide and Vault browser screens are not included in this patch.
- Flutter/Dart/Android toolchains are unavailable in this environment, so no analyzer, unit test, or APK build was run. This is a source patch, not a verified build.
