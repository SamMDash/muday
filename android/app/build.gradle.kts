import java.io.FileInputStream
import org.gradle.api.GradleException
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // Flutter 3.50 compatibility mode: required by plugins not yet migrated to built-in Kotlin.
    id("org.jetbrains.kotlin.android")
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
if (isReleaseTaskRequested) {
    if (!keystorePropertiesFile.exists()) {
        throw GradleException(
            "A release build requires android/key.properties and a valid release keystore."
        )
    }
    val requiredSigningFields = listOf(
        "storeFile",
        "storePassword",
        "keyAlias",
        "keyPassword",
    )
    val missingSigningFields = requiredSigningFields.filter {
        keystoreProperties.getProperty(it).isNullOrBlank()
    }
    if (missingSigningFields.isNotEmpty()) {
        throw GradleException(
            "Release signing configuration is incomplete. Missing: ${missingSigningFields.joinToString()}"
        )
    }
    val releaseKeystore = rootProject.file(keystoreProperties.getProperty("storeFile"))
    if (!releaseKeystore.isFile) {
        throw GradleException("The configured Android release keystore file does not exist.")
    }
}

android {
    namespace = "com.mudayshop.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // AGP 9 disables resValues by default. This app defines per-build-type
    // app_name and api_base_url resources below, so explicitly enable them.
    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Base Application ID
        applicationId = "com.mudayshop.app"
        // Workmanager's current Android implementation requires API 23+.
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode ?: 1
        versionName = flutter.versionName ?: "1.0.0"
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
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
            applicationIdSuffix = ".debug"

            isDebuggable = true

            // Environment specific strings for Debug
            resValue("string", "app_name", "MUDAY (Debug)")
            resValue("string", "api_base_url", "https://rqyudnsguyrelbgznaot.supabase.co/rest/v1")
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
            resValue("string", "app_name", "MUDAY")
            resValue("string", "api_base_url", "https://rqyudnsguyrelbgznaot.supabase.co/rest/v1")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.core:core:1.15.0")
}

flutter {
    source = "../.."
}
