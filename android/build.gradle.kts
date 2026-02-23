allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Force build directories to a path without spaces to avoid Windows path issues
val customBuildRoot = File("C:/optik_build/optik_okuyucu_son")
rootProject.buildDir = File(customBuildRoot, "root")
subprojects {
    buildDir = File(customBuildRoot, name)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
