allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Perbaikan untuk masalah "different roots" ketika project di drive berbeda
// dari Flutter SDK/Pub Cache
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    // Hanya set build directory untuk subprojects yang bukan plugin eksternal
    // Harus ditetapkan sebelum evaluasi subproject agar getDefaultProguardFile() memakai buildDirectory yang benar
    if (project.projectDir.absolutePath.startsWith(rootProject.projectDir.parentFile.absolutePath)) {
        val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
        project.layout.buildDirectory.value(newSubprojectBuildDir)
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

