Owner Info (fixed, read-only, sealed, NO password)

- Opened by seven taps on the ZEB brand in the home screen app bar (home_screen.dart -> openOwnerInfo in owner_info_fixed_page.dart).
  Seven quick taps (each within 2 s of the last) open it straight away. No password, no PIN. It is NOT connected to the PIN, the Vault
  or the private wallet.
- The page shows the fixed authorship record (authorship_record.dart, made with tool/make_authorship.py), the copyright line
  (owner_info_config.dart) and the offline health log (core/stability/zeb_log.dart). Nothing can be typed or added there.
- LOCKED FOR EVER: the record and the copyright line are sealed with a SHA-256 value (AuthorshipRecord.seal). If either is edited in the
  code the app shows "could not be verified" instead of the changed text, and test/owner_info_lock_test.dart fails so the GitHub build stops.
  Do not edit the record, the copyright line or the seal.
- owner_info_page.dart / owner_info_validation.dart (the old editable page behind the PIN) are not reachable from the app.
