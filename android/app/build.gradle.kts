import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing material lives outside version control: `android/key.properties` is
// ignored by git and points at the keystore. Local clones and PRs without the keystore
// fall back to the debug key so builds keep working; tagged CI builds pass
// -PrequireReleaseSigning=true, which turns a missing keystore into a hard failure
// instead of silently publishing a debug-signed APK. See docs/release-signing.md.
val releaseKeystoreFile = rootProject.file("key.properties")
val hasReleaseSigning = releaseKeystoreFile.exists()
val releaseKeystoreProperties = Properties()
if (hasReleaseSigning) {
    FileInputStream(releaseKeystoreFile).use { releaseKeystoreProperties.load(it) }
}
// CI sets this to "true"/"TRUE"; String.toBoolean() is case-insensitive.
val requireReleaseSigning =
    providers.gradleProperty("requireReleaseSigning").orNull?.toBoolean() ?: false
if (requireReleaseSigning && !hasReleaseSigning) {
    throw GradleException(
        "requireReleaseSigning=true but android/key.properties is missing. " +
            "Restore the WorkTrack release keystore and key.properties " +
            "(see docs/release-signing.md).",
    )
}

fun releaseSigningProperty(name: String): String {
    val value = releaseKeystoreProperties.getProperty(name)
    if (value.isNullOrEmpty()) {
        throw GradleException(
            "android/key.properties has an empty or missing '$name'. " +
                "Fill in storeFile, storePassword, keyAlias and keyPassword " +
                "(see docs/release-signing.md).",
        )
    }
    return value
}

android {
    namespace = "io.github.lexusletz.worktrack"
    // Deliberately pinned instead of using flutter.compileSdkVersion (36 in Flutter 3.50.1):
    // flutter_local_notifications 23.0.4, permission_handler_android 14.1.1 and
    // androidx.core:core(-ktx) 1.19.0 publish AAR metadata that requires compiling against
    // Android API 37, so going back to 36 breaks :app:checkDebugAarMetadata. Lowering this
    // is not a supported downgrade; revisit once Flutter's CompileSdkVersion reaches 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Fixed application id: changing it would install as a different app.
        applicationId = "io.github.lexusletz.worktrack"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                val store = rootProject.file(releaseSigningProperty("storeFile"))
                if (!store.isFile) {
                    throw GradleException(
                        "android/key.properties points 'storeFile' to '${store.absolutePath}', " +
                            "but that file does not exist. Restore the WorkTrack release " +
                            "keystore (see docs/release-signing.md).",
                    )
                }
                storeFile = store
                storePassword = releaseSigningProperty("storePassword")
                keyAlias = releaseSigningProperty("keyAlias")
                keyPassword = releaseSigningProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Real signature whenever the keystore is available; the debug key is
            // only the local fallback for clones and PRs (CI forbids it on tags).
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
