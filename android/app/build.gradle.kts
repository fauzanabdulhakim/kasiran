import java.util.Properties
import java.io.FileInputStream
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // Flutter Gradle Plugin harus diterapkan setelah Android Gradle Plugin (Built-in Kotlin / fallback dikelola FGP).
    id("dev.flutter.flutter-gradle-plugin")
}

// Muat konfigurasi keystore untuk penandatanganan rilis Play Store (tanpa mencetak rahasia ke log)
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
    !keystoreProperties.getProperty("storeFile").isNullOrBlank()
} else {
    false
}

android {
    namespace = "com.zantech.kasiran"
    compileSdk = 37 // Memenuhi kebutuhan plugin terbaru (permission_handler_android) & backward compatible
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.zantech.kasiran"
        minSdk = flutter.minSdkVersion // Android 7.0 (API 24) default Flutter
        targetSdk = flutter.targetSdkVersion // Android 16 (API 36) - wajib Google Play 2026
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Pastikan pustaka native tidak dikompresi agar AGP melakukan 16KB zip alignment
    // Wajib untuk perangkat Android 15/16+ dengan ukuran halaman memori 16KB
    packaging {
        jniLibs {
            useLegacyPackaging = false
        }
    }

    // Konfigurasi penandatanganan rilis jika keystore tersedia
    signingConfigs {
        if (hasReleaseKeystore) {
            val storeFilePath = keystoreProperties.getProperty("storeFile")
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = rootProject.file(storeFilePath)
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        debug {
            manifestPlaceholders["extractNativeLibs"] = "true"
            manifestPlaceholders["pageSizeCompat"] = "enabled"
        }
        release {
            val isBundleTask = gradle.startParameter.taskNames.any {
                it.contains("bundleRelease", ignoreCase = true)
            }
            if (!hasReleaseKeystore && (isBundleTask || System.getenv("CI") == "true")) {
                throw GradleException(
                    "Konfigurasi release signing (android/key.properties) wajib tersedia untuk build bundleRelease / CI."
                )
            }
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            manifestPlaceholders["extractNativeLibs"] = "false"
            manifestPlaceholders["pageSizeCompat"] = "disabled"
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}

dependencies {
    // AndroidX Core KTX & AppCompat untuk ContextCompat, IntentCompat, dan BiometricPrompt/FlutterFragmentActivity
    implementation("androidx.core:core-ktx:1.16.0")
    implementation("androidx.appcompat:appcompat:1.7.0")
}

// Konfigurasi packaging JNI per varian:
// - Debug: ekstrak pustaka native agar toleran saat pengembangan
// - Release: tidak dikompresi untuk kepatuhan 16KB page size alignment
androidComponents {
    onVariants(selector().withBuildType("debug")) {
        it.packaging.jniLibs.useLegacyPackaging.set(true)
    }
    onVariants(selector().withBuildType("release")) {
        it.packaging.jniLibs.useLegacyPackaging.set(false)
    }
}

