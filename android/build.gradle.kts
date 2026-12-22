allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Use API 36 for Flutter plugin libraries that declare an older compile SDK.
subprojects {
    afterEvaluate {
        if (!plugins.hasPlugin("com.android.library")) return@afterEvaluate
        val android = extensions.findByName("android") ?: return@afterEvaluate
        try {
            val setters = android.javaClass.methods.filter {
                (it.name == "setCompileSdk" || it.name == "setCompileSdkVersion") &&
                    it.parameterCount == 1
            }
            for (setter in setters) {
                val p = setter.parameterTypes[0]
                when {
                    p == Int::class.javaPrimitiveType || p == Int::class.javaObjectType -> {
                        setter.invoke(android, 36)
                        break
                    }
                    p == String::class.java -> {
                        setter.invoke(android, "android-36")
                        break
                    }
                }
            }
        } catch (_: Exception) {
            // ignore modules without a mutable compileSdk
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
