import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// Signing material is read here only; the file is git-ignored.
val keystoreProps = Properties().apply {
    val f = rootProject.file("keystore.properties")
    if (f.isFile) f.inputStream().use { load(it) }
}
val useDefaultDebugKey = project.hasProperty("useDefaultDebugKey")
val hasSigning = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !keystoreProps.getProperty(it).isNullOrBlank() }

android {
    namespace = "com.neruaka.glycoband"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.neruaka.glycoband"
        minSdk = 26
        targetSdk = 35
        versionCode = 100
        versionName = "1.0.0"
    }

    signingConfigs {
        if (hasSigning) {
            create("owner") {
                // Relative paths are tried against android/ then android/app/.
                val raw = keystoreProps.getProperty("storeFile")
                storeFile = listOf(rootProject.file(raw), project.file(raw)).firstOrNull { it.isFile }
                    ?: rootProject.file(raw)
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            // -PuseDefaultDebugKey=true: standard Android debug key (fallback when the owner key is unusable).
            if (hasSigning && !useDefaultDebugKey) signingConfig = signingConfigs.getByName("owner")
        }
        release {
            isMinifyEnabled = false
            if (hasSigning) signingConfig = signingConfigs.getByName("owner")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
}

if (!hasSigning) {
    logger.warn("android/keystore.properties missing or incomplete: APKs will be unsigned")
}

// The official XMS SDK is not redistributable; it is fetched, never committed.
val sdkAar = file("libs/xms-wearable-lib_1.4_release.aar")
val checkXmsSdk by tasks.registering {
    doFirst {
        if (!sdkAar.isFile) {
            throw GradleException(
                "XMS SDK missing: ${sdkAar.path}\n" +
                    "Run android/scripts/fetch-xms-sdk.sh first."
            )
        }
    }
}
tasks.named("preBuild") { dependsOn(checkXmsSdk) }

dependencies {
    implementation(files(sdkAar))
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
