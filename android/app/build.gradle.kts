import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// توقيع الإصدار بيتقرا من android/key.properties، والملف ده مستثنى في android/.gitignore.
// مفيش أي بيانات توقيع مكتوبة هنا. لو الملف مش موجود أو ناقصه مفتاح،
// بناء الـ release بيفشل برسالة واضحة بدل ما يطلع APK متوقّع بمفتاح غلط.
// بناء الـ debug مش بيتأثر، لأنه مش بيمر على الـ signing config ده.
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

android {
    namespace = "com.samirkahlawy.moamenpro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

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
                // مسار نسبي بيبقى من android/app/ ، والمسار المطلق بيشتغل زي ما هو.
                storeFile = file(releaseStoreFile)
            }
        }
    }

    buildTypes {
        release {
            if (releaseSigningConfigured) {
                signingConfig = signingConfigs.getByName("release")
            }
            // R8 + تقليص الموارد: بيشيل الكود والملفات غير المستخدمة من نسخة الإصدار.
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.batoulapps.adhan:adhan:1.2.1")
}

// الفشل ده بيتفعّل بس لو فيه task بتاع release في خطة البناء،
// فـ flutter run / flutter build apk --debug مش بيتأثر خالص.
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
