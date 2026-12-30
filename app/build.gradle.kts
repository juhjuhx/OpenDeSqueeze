plugins {
    id("com.android.application")
}

android {
    namespace = "io.opendesqueeze"
    compileSdk = 36

    defaultConfig {
        applicationId = "io.opendesqueeze"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "0.1.0"
    }

    sourceSets.getByName("main") {
        java.srcDir("../blood-core/bridge/android")
        jniLibs.srcDir(layout.buildDirectory.dir("generated/bloodJni"))
    }

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    packaging {
        resources.excludes += setOf("META-INF/DEPENDENCIES", "META-INF/LICENSE*", "META-INF/NOTICE*")
    }
}
