import java.awt.RenderingHints
import java.awt.image.BufferedImage
import java.io.FileInputStream
import java.util.Properties
import javax.imageio.ImageIO
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Load release signing credentials from android/key.properties
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// Bake in the Android splash mask's safe area using the original Flutter logo.
val splashResources = layout.buildDirectory.dir("generated/splashArt")
val splashSource = rootProject.file("../assets/icons/logo.png")
val splashWordmark = splashResources.map { it.file("drawable-xxxhdpi/splash_wordmark.png") }
val prepareSplashResources by tasks.registering {
    inputs.file(splashSource)
    outputs.file(splashWordmark)
    doLast {
        val logo = ImageIO.read(splashSource)
        val viewport = 1152 // 288dp at xxxhdpi
        // The transparent margins in the source keep the wordmark within the
        // inner 768px mask, including the corners of the wider text.
        val logoWidth = 720
        val logoHeight = logo.height * logoWidth / logo.width
        val splash = BufferedImage(viewport, viewport, BufferedImage.TYPE_INT_ARGB)
        val graphics = splash.createGraphics()
        try {
            graphics.setRenderingHint(
                RenderingHints.KEY_INTERPOLATION,
                RenderingHints.VALUE_INTERPOLATION_BICUBIC,
            )
            graphics.drawImage(
                logo, (viewport - logoWidth) / 2, (viewport - logoHeight) / 2,
                logoWidth, logoHeight, null,
            )
        } finally {
            graphics.dispose()
        }
        val output = splashWordmark.get().asFile
        output.parentFile.mkdirs()
        ImageIO.write(splash, "png", output)
    }
}
tasks.named("preBuild") {
    dependsOn(prepareSplashResources)
}

android {
    sourceSets.getByName("main").res.srcDir(splashResources.get().asFile)
    namespace = "com.ohoenokri.user"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.ohoenokri.user"
        // minSdk 21 = Android 5.0+ — covers virtually every phone in use.
        // (26 was blocking installs on Android 5/6/7 devices.)
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storePassword = keystoreProperties["storePassword"] as String
                // Resolve from android/ so ../ohoenokri.jks points at project root.
                // Absolute paths (D:/...) also work via rootProject.file.
                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)
            }
        }
    }

    buildTypes {
        release {
            ndk.debugSymbolLevel = "SYMBOL_TABLE"
            // Consistent release signing — same signature on every build so
            // updates install over old versions without "app not installed".
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_11)
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")
}
