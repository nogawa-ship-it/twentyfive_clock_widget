plugins {
    id("com.android.application")
    id("kotlin-android")
    // Flutter Gradle Plugin は最後に適用
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.twentyfive_clock_widget"

    compileSdk = (project.findProperty("flutter.compileSdkVersion") as String?)?.toInt() ?: 34
    ndkVersion = project.findProperty("flutter.ndkVersion") as String? ?: "25.1.8937393"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.example.twentyfive_clock_widget"
        minSdk = 24
        targetSdk = 36
        versionCode = 1
        versionName = "1.0.0"
    }

    buildTypes {
        getByName("debug") {
            isMinifyEnabled = false
            isShrinkResources = false
        }
        getByName("release") {
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}
