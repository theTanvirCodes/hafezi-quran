plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "hafeziquran.reader"
    compileSdk = 36

    defaultConfig {
        applicationId = "hafeziquran.reader"
        minSdk = 24
        targetSdk = 36
        versionCode = 2
        versionName = "1.0.1"
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    buildFeatures { compose = true }
    androidResources { noCompress += "pdf" } // read directly from the app file
    dependenciesInfo { includeInApk = false }
}

kotlin { compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) } }

dependencies {
    implementation(platform("androidx.compose:compose-bom:2025.07.00"))
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.10.1")
    testImplementation("junit:junit:4.13.2")
}

/** Puts the mushaf and the fonts, which every version of the app shares, inside the Android app. */
abstract class PrepareAssets : DefaultTask() {
    @get:InputFile abstract val pdf: RegularFileProperty
    @get:InputFiles abstract val fonts: ConfigurableFileCollection
    @get:OutputDirectory abstract val output: DirectoryProperty

    @TaskAction fun run() {
        val folder = output.get().asFile
        folder.deleteRecursively(); folder.mkdirs()

        // A website address is stamped under every page as a layer of its own (Fm0). Renaming the
        // layer leaves it undrawn; the name keeps its length, so the PDF stays valid.
        val bytes = pdf.get().asFile.readBytes()
        val stamp = "/XObject<</Fm0 ".toByteArray()
        var hidden = 0
        var i = 0
        while (i <= bytes.size - stamp.size) {
            if (bytes[i] == stamp[0] && stamp.indices.all { bytes[i + it] == stamp[it] }) {
                bytes[i + stamp.size - 2] = 'X'.code.toByte()
                hidden++; i += stamp.size
            } else i++
        }
        check(hidden > 0) { "The stamp was not found in the PDF" }
        folder.resolve("HafeziQuran.pdf").writeBytes(bytes)

        // The font files are not in the repository; without them the app uses the system font.
        fonts.files.filter { it.exists() }.forEach { it.copyTo(folder.resolve("fonts/${it.name.replace(' ', '-')}")) }
    }
}

androidComponents {
    onVariants { variant ->
        val task = tasks.register<PrepareAssets>("prepare${variant.name.replaceFirstChar(Char::uppercase)}Assets") {
            pdf.set(rootProject.file("../Resources/HafeziQuran.pdf"))
            fonts.from(fileTree(rootProject.file("../Resources/Fonts")) { include("*.ttf") })
        }
        variant.sources.assets?.addGeneratedSourceDirectory(task, PrepareAssets::output)
    }
}
