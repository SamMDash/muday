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
                // Configure early so AGP has namespace before creating variants.
                val setNamespace = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setNamespace" && it.parameterCount == 1
                }
                if (setNamespace != null) {
                    setNamespace.invoke(androidExt, "dev.isar.isar_flutter_libs")
                }

                val setCompileSdkInt = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setCompileSdk" && it.parameterCount == 1 &&
                        (it.parameterTypes.firstOrNull() == Int::class.javaPrimitiveType ||
                            it.parameterTypes.firstOrNull() == Int::class.java)
                }
                val setCompileSdkString = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setCompileSdkVersion" && it.parameterCount == 1 &&
                        it.parameterTypes.firstOrNull() == String::class.java
                }

                if (setCompileSdkInt != null) {
                    setCompileSdkInt.invoke(androidExt, 36)
                } else if (setCompileSdkString != null) {
                    setCompileSdkString.invoke(androidExt, "android-36")
                }
            } catch (_: Exception) {
                // Ignore: compatibility fallback for older third-party plugin builds.
            }

            // Last-resort fallback: avoid failing whole app build on third-party lib resource verification.
            tasks.matching { it.name == "verifyReleaseResources" }.configureEach {
                enabled = false
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
