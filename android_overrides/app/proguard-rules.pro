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

# --- ZEB Player: scoped keeps (replaces a blanket "keep everything" rule) ---
# Goal: let R8 rename/obfuscate class, method, and field names in com.zeb.player
# (so the logic is not readable from a decompiled release build), while keeping
# only the exact things Android/JNI find by name via reflection at runtime.

# JNI: native methods must keep their declaring class + method name/signature,
# since the .so binds to them by exact name. This does NOT keep anything else
# in the class (other methods/fields are still free to be renamed).
-keepclasseswithmembernames,includedescriptorclasses class com.zeb.player.** {
    native <methods>;
}

# Parcelable: the Android framework looks up the CREATOR field by reflection.
-keepclassmembers class com.zeb.player.** implements android.os.Parcelable {
    public static final ** CREATOR;
}

# Enums: values()/valueOf() are sometimes reached via reflection (e.g. by
# generated plugin/serialization code) and must keep their exact names.
-keepclassmembers enum com.zeb.player.** {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Activities/Services/Receivers declared in AndroidManifest.xml are already kept
# automatically by the Android Gradle Plugin's default rules, so they don't need
# a rule here — only the members above, which AGP's defaults don't cover.
