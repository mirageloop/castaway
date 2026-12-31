plugins {
    // Declared here so every module, including AGP's built-in Kotlin, uses the same versions.
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.jvm) apply false
    alias(libs.plugins.kotlin.compose) apply false
}
