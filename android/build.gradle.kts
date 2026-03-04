allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val p = this
    val newSubprojectBuildDir: Directory = newBuildDir.dir(p.name)
    p.layout.buildDirectory.value(newSubprojectBuildDir)

    if (p.name != "app") {
        p.evaluationDependsOn(":app")
    }

    p.afterEvaluate {
        if (p.hasProperty("android")) {
            val android = p.extensions.getByName("android")
            try {
                val getNamespace = android.javaClass.getMethod("getNamespace")
                val setNamespace = android.javaClass.getMethod("setNamespace", String::class.java)
                if (getNamespace.invoke(android) == null) {
                    val ns = "com.secure_space.generated.${p.name.replace("-", "_").replace(".", "_")}"
                    setNamespace.invoke(android, ns)
                }
            } catch (e: Exception) {
                // Skip if methods not available (older AGP)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
