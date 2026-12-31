cat <<'EOF' > "$APP_DIR/app/build.gradle"
plugins {
  id 'com.android.application'
}
android {
  namespace 'com.marathicalendar.app2027'
  compileSdk 34
  defaultConfig {
    applicationId "com.marathicalendar.app2027"
    minSdk 24
    targetSdk 34
    versionCode 1
    versionName "1.0"
  }
  buildTypes {
    release {
      minifyEnabled false
    }
  }
}
configurations.all {
  resolutionStrategy {
    force 'org.jetbrains.kotlin:kotlin-stdlib:1.8.22'
    force 'org.jetbrains.kotlin:kotlin-stdlib-jdk7:1.8.22'
    force 'org.jetbrains.kotlin:kotlin-stdlib-jdk8:1.8.22'
  }
}
dependencies {
  implementation 'androidx.appcompat:appcompat:1.7.0'
}
EOF
