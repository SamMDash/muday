allprojects {
    repositories {
        google()
        mavenCentral()
    }

    configurations.configureEach {
        resolutionStrategy.force("androidx.core:core:1.15.0")
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    if (name == "isar_flutter_libs") {
        plugins.withId("com.android.library") {
            val androidExt = extensions.findByName("android") ?: return@withId
            try {
                val getNamespace = androidExt.javaClass.methods.firstOrNull {
                    it.name == "getNamespace" && it.parameterCount == 0
                }
                val setNamespace = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setNamespace" && it.parameterCount == 1
                }

                if (getNamespace != null && setNamespace != null) {
                    val currentNamespace = getNamespace.invoke(androidExt) as? String
                    if (currentNamespace.isNullOrBlank()) {
                        setNamespace.invoke(androidExt, "dev.isar.isar_flutter_libs")
                    }
                }
            } catch (_: Exception) {
                // Ignore: compatibility fallback for older third-party plugin builds.
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
