import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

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
    // Some plugins, like better_player_plus, compile Java for version 17 but don't choose a
    // version for Kotlin. It would be the one of the JDK in use, and the build would fail
    // with any JDK other than 17.
    tasks.withType<KotlinCompile>().configureEach {
        val javaTask = name.replace("Kotlin", "JavaWithJavac")
        compilerOptions.jvmTarget.set(
            provider {
                JvmTarget.fromTarget(tasks.named<JavaCompile>(javaTask).get().targetCompatibility)
            },
        )
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
