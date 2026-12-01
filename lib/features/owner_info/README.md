Owner Info (fixed, read-only, password door)

- Opened by seven taps on the ZEB brand (home_screen.dart -> openOwnerInfo in owner_info_fixed_page.dart).
- A quiet password box opens first. The check is owner_gate.dart. It is NOT connected to the PIN, the Vault or the private wallet.
- The password is not in the code. owner_gate_data.dart holds only a salted PBKDF2-SHA256 hash, scrambled + checksummed.
  Generate/change it on a computer: python3 tool/make_owner_gate.py (password typed hidden, never written anywhere).
  Until that script is run, the door stays shut for everybody.
- Wrong password: no message, no hint. 5 wrong tries in a row -> locked 10 min, doubling each time (max 24 h), remembered after restart.
- The page shows the fixed authorship record (authorship_record.dart, made with tool/make_authorship.py), the copyright line
  (owner_info_config.dart) and the offline health log (core/stability/zeb_log.dart). Nothing can be typed or added there.
- owner_info_page.dart / owner_info_validation.dart (the old editable page behind the PIN) are no longer reachable from the app.
