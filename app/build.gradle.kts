import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

// The release key lives outside the repo. This file names it and holds its passwords:
// storeFile, storePassword, keyAlias, keyPassword. Without it, release builds are unsigned.
val signingFile = providers.environmentVariable("CASTKEEPER_SIGNING")
    .orElse(providers.systemProperty("user.home").map { "$it/.config/castkeeper/signing.properties" })
val signing = providers.fileContents(layout.file(signingFile.map { File(it) })).asText.orNull
    ?.let { text -> Properties().apply { load(text.reader()) } }

android {
    namespace = "io.github.ryanmwright.castkeeper"
    compileSdk = 36
    buildToolsVersion = "36.0.0"

    defaultConfig {
        applicationId = "io.github.ryanmwright.castkeeper"
        minSdk = 29
        // 37 brings local-network permission rules: see docs/DESIGN.md section 5 before raising it.
        targetSdk = 36
        // Published builds pass both; scripts/release.sh uses minutes since the epoch.
        versionCode = providers.gradleProperty("castkeeper.versionCode").map(String::toInt).getOrElse(1)
        versionName = providers.gradleProperty("castkeeper.versionName").getOrElse("0.1.0-dev")
    }

    signingConfigs {
        if (signing != null) {
            create("release") {
                storeFile = file(signing.getProperty("storeFile"))
                storePassword = signing.getProperty("storePassword")
                keyAlias = signing.getProperty("keyAlias")
                keyPassword = signing.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
            isMinifyEnabled = false
        }
        debug {
            // Installs next to the published app, which has a different signer.
            applicationIdSuffix = ".debug"
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures { compose = true }

    lint {
        abortOnError = true
        // Versions are pinned on purpose; see gradle/libs.versions.toml.
        disable += setOf("GradleDependency", "NewerVersionAvailable", "AndroidGradlePluginVersion", "OldTargetApi")
    }
}

kotlin {
    compilerOptions { jvmTarget = JvmTarget.JVM_17 }
}

dependencies {
    implementation(project(":core"))
    implementation(libs.androidx.core)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
    implementation(libs.compose.tooling.preview)
    debugImplementation(libs.compose.tooling)
}
