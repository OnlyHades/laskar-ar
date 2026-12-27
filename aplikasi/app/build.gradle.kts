plugins {
    id("com.android.application")
}

android {
    namespace = "com.amaurystudios.laskar"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.amaurystudios.laskar"
        minSdk = 28
        targetSdk = 36
        versionCode = 5
        versionName = "0.1.4"
        // Hampir semua HP sejak 2017 memakai arm64. HP 32 bit lama ikut didukung lewat -PsemuaCpu.
        ndk {
            abiFilters += if (project.hasProperty("semuaCpu")) listOf("arm64-v8a", "armeabi-v7a") else listOf("arm64-v8a")
        }
    }

    signingConfigs {
        // Kunci uji coba, supaya APK baru bisa menimpa APK lama di HP. Untuk Play Store pakai kunci sendiri.
        create("uji") {
            storeFile = rootProject.file("kunci-uji/uji.keystore")
            storePassword = "android"
            keyAlias = "laskar"
            keyPassword = "android"
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("uji")
        }
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("uji")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // Isi permainan hasil ekspor Godot; dibuat ulang oleh siapkan.ps1.
    sourceSets["main"].assets.directories += listOf("src/main/assets", rootProject.file("isi-permainan").path)

    androidResources {
        // Isi permainan Godot memakai folder berawalan titik, yang biasanya dibuang alat Android.
        ignoreAssetsPattern = "!.svn:!.git:!.gitignore:!.ds_store:!*.scc:<dir>_*:!CVS:!thumbs.db:!picasa.ini:!*~"
        noCompress += listOf("tflite")
    }

    packaging {
        jniLibs.useLegacyPackaging = true
        resources.excludes += setOf("META-INF/versions/9/OSGI-INF/MANIFEST.MF", "META-INF/DEPENDENCIES")
    }
}

dependencies {
    implementation("org.godotengine:godot:4.8.0.stable")
    implementation("androidx.core:core-splashscreen:1.2.0")
    implementation("androidx.fragment:fragment:1.9.1")
    implementation("androidx.camera:camera-core:1.7.0")
    implementation("androidx.camera:camera-camera2:1.7.0")
    implementation("androidx.camera:camera-lifecycle:1.7.0")
    implementation("com.google.mediapipe:tasks-vision:1.5.0")

    testImplementation("junit:junit:4.13.2")
}