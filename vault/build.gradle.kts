plugins {
    alias(libs.plugins.kotlin.jvm)
    alias(libs.plugins.kotlin.serialization)
}

kotlin { jvmToolchain(21) }

dependencies {
    implementation(project(":core-domain"))
    implementation(libs.bc.prov)
    implementation(libs.bc.pkix)
    implementation(libs.coroutines.core)
    implementation(libs.serialization.json)
    implementation(libs.okio)
    implementation(libs.slf4j.api)

    testImplementation(libs.kotlin.test)
    testImplementation(libs.junit.jupiter)
    testImplementation("com.squareup.okio:okio-fakefilesystem:3.9.1")
}

tasks.test { useJUnitPlatform() }
