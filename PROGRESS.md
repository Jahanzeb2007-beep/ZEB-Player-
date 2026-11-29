# ZEB Player - PROGRESS (re-upload this zip in a new chat to continue)

## Owner Info (7 taps)
- [x] O1a owner_info_validation.dart  - received, reviewed OK (saved in lib/features/owner_info/)
- [x] O1b owner_info_page.dart        - received, reviewed, 4 small fixes applied (retry label, LTR numbers, keyboard learning off)
- [x] O1c test/owner_info_validation_test.dart - received, expectations checked by hand against the validator; import changed to package:zeb_player/...
- [x] O3  DONE by Claude: 7 taps wired (home_screen.dart -> VaultAccess.unlock -> OwnerInfoPage); en/ur/hi text (security_labels.dart + test); FLAG_SECURE (MainActivity.kt 'secure' + core/security/secure_screen.dart) on Owner Info page and PIN screens
- [ ] Copyright line: owner must supply text -> lib/features/owner_info/owner_info_config.dart (kOwnerCopyrightLine, empty now)

## STAGE ORDER (owner decision): 1) Owner Info 100%  2) PIN Vault 100%  3) Recovery/Restore 100%  -> then continue the app
Owner Info: DONE except the Copyright line text (owner supplies).

## PIN Vault - core fixes done by Claude (PV1)
- [x] schema v2: pin_attempts table + DbPinAttemptStore (lock survives app restart); VaultAccess now uses it
- [x] VaultAuth.hasRecoveryKey(), changePin(old,new)
- [x] VaultKeyStore throws VaultKeyMissingException instead of silently making a new key when the vault file exists
- [x] AppDatabases.openVault no longer remembers a failed open
- [x] test/vault_auth_test.dart
- [ ] PV2 ChatGPT: Forgot-PIN screen + Change-PIN screen
- [ ] PV3 ChatGPT: fingerprint (local_auth) + settings toggle
- [ ] PV4 ChatGPT: App Lock (auto-lock on background) + Child Lock + Protected settings
- [ ] PV5 ChatGPT/Kotlin: hide / unhide real files (private folder, scoped storage) + vault screens (folders, items)
- [ ] PV6 Claude: handle VaultKeyMissingException in UI (offer backup restore)

## PIN Vault (security stage)
- [x] O2a lib/features/security/pin_rules.dart - received, reviewed OK (PinPolicy, PinAttemptLimiter, stores)
- [x] O2b lib/features/security/pin_gate.dart - received, reviewed, 4 fixes applied (back blocked on Recovery Key screen; setPin failure returns to Create; failed attempt counted BEFORE slow verify; cleanup)
- [x] O2c test/pin_rules_test.dart - received, all expectations hand-checked against pin_rules.dart
- KNOWN LIMIT (fix later in DB store): lockout uses wall-clock time, so moving the phone clock forward skips a lock. Fix: store elapsedRealtime + boot id.
- NOTE for gate review: register the failed attempt BEFORE slow verify finishes, or at least guard against app kill during verify.
- TODO later: showPinGate uses InMemoryPinAttemptStore by default -> add DB-backed store (lockout must survive app restart).
- TODO later: FLAG_SECURE on the Recovery Key screen; clipboard copy of the key is readable by other apps on old Android (consider removing Copy or auto-clearing).
- TODO later: if app is killed on the Recovery Key screen the key is lost -> add 'make a new Recovery Key' after PIN login.
- TODO later: _initialize() error path shows Enter PIN even if hasPin() failed -> add Retry.
