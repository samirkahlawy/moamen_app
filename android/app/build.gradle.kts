import java.util.Properties
import java.io.FileInputStream
import com.android.build.api.dsl.ApplicationExtension
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasKeystoreProperties = keystorePropertiesFile.exists()
if (hasKeystoreProperties) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

val requiredSigningProperties =
    listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingSigningProperties = if (hasKeystoreProperties) {
    requiredSigningProperties.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
} else {
    requiredSigningProperties
}
val releaseSigningConfigured = missingSigningProperties.isEmpty()

extensions.configure<ApplicationExtension> {
    namespace = "com.samirkahlawy.moamenpro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // Built-in Kotlin inherits its JVM target from compileOptions.targetCompatibility.
    defaultConfig {
        applicationId = "com.samirkahlawy.moamenpro"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningConfigured) {
            val releaseStoreFile = keystoreProperties.getProperty("storeFile")!!
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")!!
                keyPassword = keystoreProperties.getProperty("keyPassword")!!
                storePassword = keystoreProperties.getProperty("storePassword")!!
                storeFile = file(releaseStoreFile)
            }
        }
    }

    buildTypes {
        release {
            if (releaseSigningConfigured) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.fromTarget("17")
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.batoulapps.adhan:adhan:1.2.1")
}

if (!releaseSigningConfigured) {
    val appProjectPath = project.path
    gradle.taskGraph.whenReady {
        val releaseTask = allTasks.firstOrNull { task ->
            task.path.startsWith("$appProjectPath:") && task.name.endsWith("Release")
        }
        if (releaseTask != null) {
            val reason = if (!hasKeystoreProperties) {
                "ملف android/key.properties مش موجود"
            } else {
                "android/key.properties ناقصه: ${missingSigningProperties.joinToString(", ")}"
            }
            throw GradleException(
                "$reason. التوقيع مطلوب لبناء ${releaseTask.path}، " +
                    "ومفيش أي مفتاح بديل مضمّن في المشروع. " +
                    "اعمل الملف بالمفاتيح storeFile و storePassword و keyAlias و keyPassword، " +
                    "أو ابني نسخة debug للاختبار.",
            )
        }
    }
}

flutter {
    source = "../.."
}
