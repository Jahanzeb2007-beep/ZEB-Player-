// Test harness: builds the REAL adaptive sources (../../kotlin, ../../native, ../../rust) into a tiny app
// so they can be exercised on emulators of every Android version. Not shipped to users.
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.zeb.player.adaptive.harness"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.zeb.player.adaptive.harness"
        minSdk = 21
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        // CI emulators are x86_64; pass -PzebAbis=arm64-v8a,armeabi-v7a,x86_64 to change
        val abis = (project.findProperty("zebAbis") as String? ?: "x86_64").split(",")
        ndk { abiFilters += abis }
        externalNativeBuild { cmake { arguments += listOf("-DANDROID_STL=c++_static") } }
    }

    externalNativeBuild {
        cmake {
            path = file("../../native/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    sourceSets {
        getByName("main") {
            java.srcDir("../../kotlin")                 // the real Kotlin sources
            jniLibs.srcDir("../../rust/jniLibs")        // libzeb_brain.so built by cargo-ndk
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }

    testOptions {
        // no animations on emulators, and keep the device untouched between tests
        animationsDisabled = true
    }
}

dependencies {
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
    androidTestImplementation("androidx.test:core-ktx:1.6.1")
    androidTestImplementation("junit:junit:4.13.2")
}
