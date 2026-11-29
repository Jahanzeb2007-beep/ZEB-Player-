# PV5 — Child Lock and Protected Settings

## Included

1. Player Child Lock unlock now requires Vault authentication. A long press opens the Vault PIN/biometric gate instead of directly clearing the lock flag.
2. Settings requires Vault authentication before any settings controls are shown. Cancel/failure leaves the protected content hidden and offers a retry action.
3. Existing App Lock and biometric preference storage are reused; no PIN or biometric material is written to SharedPreferences.

## Security boundary

Child Lock blocks in-player touch gestures and controls. It is not a system kiosk mode, cannot prevent Android navigation/home/notification shade, and does not stop someone from force-stopping the app.

## Checks / limitations

- Reviewed the edited Dart source and confirmed imports/route structure by inspection.
- Flutter/Dart SDK and Android SDK are not available here; `flutter analyze`, tests, and APK build were not run.
- Test on device: create Vault PIN, enroll biometric, play a video, enable Child Lock, verify long press asks for PIN/biometric, cancel and confirm lock remains, authenticate and confirm controls return. Then open Settings and verify cancel/failure keeps settings hidden.
