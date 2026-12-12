allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Align plugin subprojects' Kotlin JVM target with their declared Java target
// (needed on JDK 21 + Kotlin 2.4 for plugins like tflite_flutter targeting Java 11).
subprojects {
    if (project.name != "app") {
        plugins.withId("org.jetbrains.kotlin.android") {
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                val androidExt = project.extensions.findByName("android")
                val javaVersion = try {
                    val compileOpts = androidExt?.javaClass?.getMethod("getCompileOptions")?.invoke(androidExt)
                    compileOpts?.javaClass?.getMethod("getTargetCompatibility")?.invoke(compileOpts)?.toString()
                } catch (_: Exception) {
                    null
                }
                if (javaVersion != null) {
                    val normalized = if (javaVersion == "1.8") "1.8" else javaVersion.removePrefix("VERSION_").replace("_", ".")
                    compilerOptions {
                        jvmTarget.set(
                            org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(normalized)
                        )
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
