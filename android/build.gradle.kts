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
    project.evaluationDependsOn(":app")

    fun fixNamespace(p: Project) {
        if (p.hasProperty("android")) {
            val android = p.extensions.findByName("android")
            if (android is com.android.build.gradle.BaseExtension) {
                if (android.namespace == null) {
                    android.namespace = p.group.toString().takeIf { it.isNotEmpty() } ?: "dev.isar.isar_flutter_libs"
                }
            }
        }
    }

    if (state.executed) {
        fixNamespace(this)
    } else {
        afterEvaluate {
            fixNamespace(this)
            
            // Try to force compileSdkVersion to 35 for subprojects
            if (hasProperty("android")) {
                val android = extensions.findByName("android")
                if (android is com.android.build.gradle.BaseExtension) {
                    try {
                        android.compileSdkVersion(36)
                        android.defaultConfig.targetSdkVersion(36)
                    } catch (e: Exception) {
                        // Sometimes it's too late to set compileSdk
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
