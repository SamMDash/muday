allprojects {
    repositories {
        google()
        mavenCentral()
        // Jitpack for open-source Android libraries
        maven { url = uri("https://jitpack.io") }
    }
}

val newBuildDir = rootProject.layout.projectDirectory.dir("../build")
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val newSubprojectBuildDir = newBuildDir.dir(name)
    layout.buildDirectory.set(newSubprojectBuildDir)
}

subprojects {
    evaluationDependsOn(":app")
}

// Stripe's Android SDK declares the optional Issuing push-provisioning library
// as compileOnly. Its POM pulls Google's private TapAndPay SDK at runtime,
// which is not published to public Maven repositories. AGP 9 release lint now
// resolves that runtime edge even when the app does not use push provisioning.
// Remove only that unavailable optional edge from Stripe's lint metadata; this
// does not affect Stripe Payments or Google Pay. Apps implementing Issuing
// push provisioning must provide Google's private SDK separately.
subprojects {
    if (name == "stripe_android") {
        dependencies.components.withModule("com.stripe:stripe-android-issuing-push-provisioning") {
            allVariants {
                withDependencies {
                    removeAll {
                        it.group == "com.google.android.gms" &&
                            it.name == "play-services-tapandpay"
                    }
                }
            }
        }
    }
}


tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
