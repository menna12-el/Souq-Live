plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}
android {
    namespace = "com.example.souq_live_app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.souq_live_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    flavorDimensions += "app"

    productFlavors {
        create("warehouse") {
            dimension = "app"
            applicationId = "com.souqlive.warehouse"
            resValue("string", "app_name", "Souq Live Warehouse")
        }

        create("cashier") {
            dimension = "app"
            applicationId = "com.souqlive.cashier"
            resValue("string", "app_name", "Souq Live Cashier")
        }

        create("owner") {
            dimension = "app"
            applicationId = "com.souqlive.owner"
            resValue("string", "app_name", "Souq Live Owner")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}