import java.io.FileInputStream
import org.gradle.api.GradleException
import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val isReleaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

android {
    namespace = "com.hibir.zemen"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Base Application ID
        applicationId = "com.hibir.zemen"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        getByName("debug") {
            storeFile = file(System.getProperty("user.home") + "/.android/debug.keystore")
            storePassword = "android"
            keyAlias = "AndroidDebugKey"
            keyPassword = "android"
        }

        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
                val storePath = keystoreProperties["storeFile"] as String?
                storeFile = if (storePath.isNullOrBlank()) null else rootProject.file(storePath)
                storePassword = keystoreProperties["storePassword"] as String?
            } else {
                // Fallback for local builds if key.properties doesn't exist
                storeFile = file("zemen_release.keystore")
                storePassword = "samuel@16"
                keyAlias = "zemen_release"
                keyPassword = "samuel@16"
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
            
            // Changes package to com.hibir.zemen.debug for your Firebase Debug App
            applicationIdSuffix = ".debug"
            isDebuggable = true
            
            // Environment specific strings for Debug
            resValue("string", "app_name", "Zemen (Debug)")
            resValue("string", "firebase_environment", "debug")
            resValue("string", "api_base_url", "https://api.zemen.com")
        }

        release {
            signingConfig = signingConfigs.getByName("release")

            // Security and Optimization
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            
            // Environment specific strings for Production
            resValue("string", "app_name", "Zemen")
            resValue("string", "firebase_environment", "prod")
            resValue("string", "api_base_url", "https://api.zemen.com")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.core:core:1.15.0")
}

flutter {
    source = "../.."
}