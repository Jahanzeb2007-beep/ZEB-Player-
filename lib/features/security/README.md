Security: PIN screens (pin_gate.dart), PIN rules and lockout (pin_rules.dart), the one door to the vault (vault_access.dart), UI text in en/ur/hi (security_labels.dart). Vault database and PIN logic are in lib/data.


## PIN recovery and change (PV2)
- `ForgotPinScreen` is opened from the PIN gate and verifies the stored Recovery Key before setting a replacement PIN. It does not delete or recreate the vault database or hidden files.
- A successful recovery clears the failed-attempt counter/lock. The existing Recovery Key remains valid after a PIN reset; rotate it separately only when a secure re-display flow is available.
- `ChangePinScreen.open(context, auth, languageCode)` provides a current-PIN + new-PIN flow. It is reusable but is not yet connected to a Settings menu item.
- Lockout durations are 5 minutes after failure 5, 15 minutes after failure 6, 30 minutes after failure 7, and 60 minutes from failure 8 onward.


## Biometric Vault unlock (PV3)
- Biometric unlock is opt-in: after the owner successfully creates or enters the Vault PIN, the gate offers enrollment only when Android reports an enrolled biometric.
- Enrollment itself requires a successful Android biometric prompt. Later unlocks can use the device biometric button; the PIN and Recovery Key flows remain available.
- Native bridge: `zeb/biometric` in `MainActivity.kt`. Android 6-8 uses the fingerprint API with a small confirmation dialog; Android 9+ uses the platform BiometricPrompt where available. Android 5 has no supported platform biometric API, so the PIN remains the only gate there.
- The app never reads or stores fingerprint/face templates. Only the owner's opt-in flag is stored locally. This is a convenience gate, not a cryptographic replacement for the Vault's encrypted database key.

## App Lock (PV4)
`AppLockGuard` wraps the app home route. When enabled from Settings > Security, it requires the existing Vault authentication gate on cold start and after backgrounding. If biometric unlock was previously enrolled, the same PIN gate can offer it; PIN is always the fallback. The setting itself is a non-secret boolean in local preferences. Child Lock and protected settings are separate future work.


## PV5 — Child Lock and Protected Settings

- The in-player Child Lock continues to block touch gestures and playback controls. Long-pressing the lock badge now opens the existing Vault authentication gate; it no longer unlocks by gesture alone. The Vault PIN remains the fallback when biometrics are unavailable or not enrolled.
- Opening Settings requires Vault authentication. If the user cancels or authentication fails, settings controls are not rendered; the user can retry.
- This protects the Settings route contents, including appearance, language, player preferences, and security switches.
- Child Lock is a per-playback-session control lock, not an Android parental-control profile and not a restriction on leaving the player through system navigation.
- Validation performed for this patch: source-level review and archive integrity only. Flutter analyze, Android build, and device interaction tests were not available in this environment.
