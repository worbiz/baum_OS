pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "opencode-vault-media"

include(
    "core-domain",
    "vault",
    "engine-ytdlp",
    "media-transcode",
    "metadata",
    "export",
    "app-desktop",
    "app-android",
)
