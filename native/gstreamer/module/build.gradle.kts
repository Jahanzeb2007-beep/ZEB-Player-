// Gradle module for ZEB's GStreamer engine (copied to third_party/zebgst by
// tool/build_gstreamer_ext.sh and wired into the app by tool/prepare_android.py).
// The native libraries are already built by ndk-build (src/main/jniLibs), so this module is
// only a container: .so files + the Java classes GStreamer generates + its assets.
plugins {
    id("com.android.library")
}

android {
    namespace = "com.zeb.gst"
    compileSdk = 36

    defaultConfig {
        minSdk = 21
        consumerProguardFiles("proguard-rules.txt")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    lint {
        abortOnError = false
        checkReleaseBuilds = false
    }
}
