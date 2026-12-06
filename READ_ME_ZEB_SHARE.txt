ZEB SHARE  -  zip ko repo ke ROOT par extract karo (same folder paths).

NAYI files (sirf add hongi):
  lib/features/share/*          (10 Dart files)
  test/share/*                  (3 test files, 34 tests)
  android_overrides/.../ShareNative.kt
  .github/workflows/share-check.yml
  docs/ZEB_SHARE.md

BADLI hui files (4)  -  agar aapki main files alag hain to ye zip ki files upar overwrite mat karo,
PATCHES_FOR_YOUR_MAIN_FILES.diff se sirf wo lines add karo:
  lib/features/library/library_screen.dart        (long-press menu: "Send with ZEB Share")
  lib/features/settings/settings_screen.dart      (Settings me ZEB Share tile)
  android_overrides/.../MainActivity.kt           (ShareNative register + permission result + dispose)
  android_overrides/app/src/main/AndroidManifest.xml  (permissions + ShareService)

pubspec.yaml me koi naya package nahi chahiye (crypto, shared_preferences pehle se hain).
Phir: Actions > "ZEB Player - SHARE CHECK" > Run workflow.
