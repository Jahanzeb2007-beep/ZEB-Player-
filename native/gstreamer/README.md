# GStreamer engine (engine name: `gstreamer`)

Built into the app by CI. Nothing to download by hand.

| File | Role |
|------|------|
| `jni/zebgst.c` | JNI bridge: one `playbin` pipeline per player, draws into a Flutter texture (glimagesink + Surface) |
| `jni/Android.mk`, `jni/Application.mk` | ndk-build: plugin list (LGPL only), 16 KB page alignment |
| `module/` | Gradle library module template (prebuilt .so + generated GStreamer Java + assets) |
| `../../tool/build_gstreamer_ext.sh` | Downloads the official GStreamer Android SDK, checks licence + checksum, runs ndk-build, creates `third_party/zebgst` |
| `../../android_overrides/.../ZebGstNative.java`, `GstPlayer.kt` | App side (compiles even when the module is absent) |

See `docs/GSTREAMER_NOTES.md` for the purpose, the Auto-engine rules, size and limits.
