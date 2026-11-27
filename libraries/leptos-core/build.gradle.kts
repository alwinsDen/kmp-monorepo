plugins {
    alias(libs.plugins.kotlinMultiplatform)
    alias(libs.plugins.kotlinSerialization)
    alias(libs.plugins.androidMultiplatformLibrary)
    alias(libs.plugins.kmpgen)
}

group = "com.alwinsden.leptoscore"
version = "1"

kotlin {
    jvm()
    android {
        namespace = "com.alwinsden.leptoscore"
        compileSdk = libs.versions.android.compileSdk.get().toInt()
        minSdk = libs.versions.android.minSdk.get().toInt()
    }
    // build targets for the ios.
    listOf(
        iosArm64(),
        iosSimulatorArm64()
    ).forEach { iosTarget ->
        iosTarget.binaries.framework {
            baseName = "LeptosCore"
            isStatic = true
        }
    }

    sourceSets {
        commonMain{
            dependencies {
                implementation(ktorLibs.client.core)
                implementation(ktorLibs.client.contentNegotiation)
                implementation(ktorLibs.serialization.kotlinx.json)
                implementation(libs.kotlinx.datetime)
            }
        }
        jvmMain.dependencies { implementation(ktorLibs.client.cio) }
        androidMain.dependencies { implementation(ktorLibs.client.okhttp) }
        iosMain.dependencies { implementation(ktorLibs.client.darwin) }
    }
}

kmpgen {
    spec(
        packageName = "com.alwinsden.leptoscore.openrouter"
    ) {
        specFile = file("openrouter-api-v1.yaml")
        limitApis = setOf("Models", "Chat")
    }
}
