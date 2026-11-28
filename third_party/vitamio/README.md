# Vitamio (optional engine)

Vitamio is discontinued and is not on Maven, so it cannot be downloaded by the build.
To enable it in your direct-APK builds:

1. Get a Vitamio 5.x `.aar` that you are licensed to use.
2. Save it here as `third_party/vitamio/vitamio.aar` and commit it.
3. Push. `tool/prepare_android.py` links it automatically; the Auto engine will then
   use it as a last-resort engine.

Notes: Vitamio is 32-bit only, so it is used only on 32-bit phones. It is skipped on
16 KB page-size devices. Do not ship it in a Google Play build. Without this file the
app works normally and simply does not list Vitamio.
