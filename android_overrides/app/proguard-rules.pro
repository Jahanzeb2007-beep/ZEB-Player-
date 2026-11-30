# ZEB Player R8 / ProGuard rules.
# Kept broadly on purpose: native-backed player engines use JNI and reflection.
# If a release build crashes in an engine, send the stack trace; do not remove the keep rule blindly.

-keep class io.flutter.** { *; }
-keep class org.videolan.** { *; }
-keep class androidx.media3.** { *; }
-keep class com.alexmercerind.** { *; }
-keep class com.google.android.gms.cast.** { *; }
-keep class com.google.android.exoplayer2.** { *; }

# Flutter deferred components reference Play Core, which ZEB Player does not use.
-dontwarn com.google.android.play.core.**
-dontwarn org.videolan.**

-keep class com.zeb.player.** { *; }

# On-device subtitle translation.
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# GStreamer engine: Java classes are called from native code by name.
-keep class org.freedesktop.gstreamer.** { *; }
-dontwarn org.freedesktop.gstreamer.**
