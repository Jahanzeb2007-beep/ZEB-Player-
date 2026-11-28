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

# Media3 Transformer (clip export) and the reflection-driven Ijk / Vitamio engines.
-keep class androidx.media3.transformer.** { *; }
-keep class androidx.media3.effect.** { *; }
-keep class tv.danmaku.ijk.** { *; }
-keep class io.vov.vitamio.** { *; }
-dontwarn tv.danmaku.ijk.**
-dontwarn io.vov.vitamio.**
-keep class com.zeb.player.** { *; }
