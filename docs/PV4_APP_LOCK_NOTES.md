# PV4 — App Lock

## Included
- App-wide guard attached to the home route.
- Opt-in Settings > Security switch.
- Enabling and disabling the switch both require successful Vault authentication.
- Cold-start and background/resume lock checks.
- Reuses the Vault PIN gate; if PV3 biometric enrollment is active, that same gate can offer biometric authentication. PIN remains available as fallback.
- Stores only a boolean preference. PIN verifiers and Vault data remain in the encrypted Vault database; biometric templates are never read by ZEB Player.

## Android behavior
- App lock is app-level re-authentication, not a replacement for Android device lock or SQLCipher encryption.
- Android biometric support depends on the device and the native bridge delivered in PV3.
- Android 5 uses PIN because platform biometric APIs are unavailable there.

## Not included in PV4
- Child Lock / parental restrictions.
- Protected settings requiring re-authentication for each sensitive setting.
- Automatic screen timeout while the app remains foregrounded.

## Verification status
Static source inspection and ZIP integrity checks only. Flutter analyze, Dart tests, Android compilation, and physical-device lifecycle/biometric tests were not run because the required toolchains/devices are unavailable in this environment.
