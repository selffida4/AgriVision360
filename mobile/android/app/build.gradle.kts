import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val evaluation = providers.gradleProperty("dart-defines").orNull
    ?.split(",")?.any { encoded ->
        String(Base64.getDecoder().decode(encoded)).startsWith("FYP_EVALUATION_CA=")
    } == true

android {
    namespace = "com.agrivision.agrivision360"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.agrivision.agrivision360"
        manifestPlaceholders["appLabel"] = if (evaluation) "AgriVision360 Evaluation" else "AgriVision360"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        debug {
            // A separate review install keeps the Vivo's original reminder and session intact.
            applicationIdSuffix = if (providers.gradleProperty("stage5Review").orNull == "true") {
                ".stage5review"
            } else if (providers.gradleProperty("stage4Review").orNull == "true") {
                ".stage4review"
            } else if (providers.gradleProperty("stage3Review").orNull == "true") {
                ".stage3review"
            } else {
                ".stage1"
            }
        }
    }
}

flutter {
    source = "../.."
}
