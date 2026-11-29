# ZEB Player - GStreamer engine: ndk-build application settings.
APP_ABI := armeabi-v7a arm64-v8a
APP_STL := c++_shared
APP_PLATFORM := android-21

# Google Play needs 16 KB page-size compatible libraries (Android 15+).
# NDK r27 needs the flag, r28+ does it by default; both are harmless together.
APP_SUPPORT_FLEXIBLE_PAGE_SIZES := true
APP_LDFLAGS += -Wl,-z,max-page-size=16384
