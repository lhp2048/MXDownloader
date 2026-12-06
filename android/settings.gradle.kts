pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        mavenCentral()
        gradlePluginPortal()
    }
}

// 插件自己的 buildscript 仍会访问 Maven Central。本机到中央仓库容易读超时，
// 所以在每个工程求值前先挂上国内镜像。
gradle.beforeProject {
    val mirrors = listOf(
        "https://maven.aliyun.com/repository/public",
        "https://maven.aliyun.com/repository/gradle-plugin",
    )
    buildscript.repositories.apply {
        mirrors.forEach { mirror ->
            maven { url = uri(mirror) }
        }
    }
    repositories.apply {
        mirrors.forEach { mirror ->
            maven { url = uri(mirror) }
        }
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
