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

// Some Flutter plugins (e.g. jni, used by path_provider_android) only set
// their Android namespace behind a check that fails under AGP 9 when the
// build is started from Android Studio. Give any library without one a
// namespace from its Gradle group so the IDE Run button works.
subprojects {
    plugins.withId("com.android.library") {
        extensions.getByName("android").withGroovyBuilder {
            if (getProperty("namespace") == null) {
                setProperty("namespace", project.group.toString())
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
