plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "app.userheaven.hisabnikash"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Same package id as the earlier Capacitor app, so this installs over it.
        applicationId = "app.userheaven.hisabnikash"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        // CI passes the workflow run number as versionCode so every Play upload is newer than the last.
        versionCode = (project.findProperty("versionCodeOverride") as String?)?.toInt() ?: flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // One fixed debug key (not a secret) so every CI-built APK is signed the same way and installs
        // over the previous one (and over the earlier Capacitor app): shop data stays in the cloud + on the phone.
        getByName("debug") {
            storeFile = file("hisab-debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        // Release signing comes from the environment (GitHub Actions secrets); nothing secret is in the repo.
        create("release") {
            val ks = System.getenv("KEYSTORE_FILE")
            if (!ks.isNullOrEmpty()) {
                storeFile = file(ks)
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // The APK is signed with the fixed debug key (installable everywhere); the AAB for Play is signed
            // afterwards with the upload key, or here when KEYSTORE_FILE is set.
            signingConfig = if (!System.getenv("KEYSTORE_FILE").isNullOrEmpty()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
