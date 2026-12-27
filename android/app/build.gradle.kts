import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}

fun signingProperty(name: String): String {
    val value = keystoreProperties.getProperty(name)
    require(!value.isNullOrBlank() && !value.startsWith("REEMPLAZAR_")) {
        "Completa la propiedad $name en android/key.properties (solo local)."
    }
    return value
}

android {
    namespace = "pe.edu.unsaac.wallet_unsaac"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // Optional workstation-only TLS configuration; never part of release.
    val localDebugManifest = file("src/localDebug/AndroidManifest.xml")
    if (localDebugManifest.exists()) {
        sourceSets.getByName("debug") {
            manifest.srcFile(localDebugManifest)
            res.srcDir("src/localDebug/res")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "pe.edu.unsaac.wallet_unsaac"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            manifestPlaceholders["appLabel"] = "Wallet UNSAAC DEV"
        }
        create("prod") {
            dimension = "environment"
            manifestPlaceholders["appLabel"] = "Wallet UNSAAC"
        }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                storeFile = file(signingProperty("storeFile"))
                storePassword = signingProperty("storePassword")
                keyAlias = signingProperty("keyAlias")
                keyPassword = signingProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Local fallback follows the guide; never upload a debug-signed AAB.
            signingConfig = signingConfigs.getByName(
                if (keystorePropertiesFile.exists()) "release" else "debug"
            )
        }
    }
}

// DEV es local: no procesar la configuración Firebase de producción para él.
tasks.matching {
    it.name.startsWith("processDev") && it.name.endsWith("GoogleServices")
}.configureEach {
    enabled = false
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
