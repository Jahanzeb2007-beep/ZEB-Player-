// Gradle module for ZEB's own FFmpeg audio decoders (copied to third_party/zebffmpeg by
// tool/build_ffmpeg_ext.sh). Wired into the app by tool/prepare_android.py.
plugins {
    id("com.android.library")
}

android {
    namespace = "androidx.media3.decoder.ffmpeg"
    compileSdk = 36

    defaultConfig {
        minSdk = 21
        ndk { abiFilters += listOf("armeabi-v7a", "arm64-v8a") }
        consumerProguardFiles("proguard-rules.txt")
    }

    externalNativeBuild {
        cmake {
            path = file("src/main/jni/CMakeLists.txt")
            version = "3.22.1"
        }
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

// FfmpegAudioRenderer (copied from Media3) overrides an API that Media3 itself marks deprecated.
// It still works, so the compiler note is switched off for this module.
tasks.withType<JavaCompile>().configureEach {
    options.compilerArgs.addAll(listOf("-Xlint:-deprecation", "-nowarn"))
}

dependencies {
    api("androidx.media3:media3-decoder:1.8.0")
    implementation("androidx.media3:media3-exoplayer:1.8.0")
    implementation("androidx.annotation:annotation:1.9.1")
    compileOnly("org.checkerframework:checker-qual:3.49.0")
}
