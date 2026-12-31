#!/usr/bin/env bash
set -euo pipefail

APP_DIR="android-app"
PKG_PATH="com/marathicalendar/app2027"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/app/src/main/java/$PKG_PATH"
mkdir -p "$APP_DIR/app/src/main/res/layout"
mkdir -p "$APP_DIR/app/src/main/res/values"
mkdir -p "$APP_DIR/app/src/main/assets"

for f in index.html manifest.json sw.js icon-192.svg icon-512.svg; do
  if [ -f "$f" ]; then
    cp "$f" "$APP_DIR/app/src/main/assets/"
  fi
done

cat <<'EOF' > "$APP_DIR/settings.gradle"
pluginManagement {
  repositories {
    google()
    mavenCentral()
    gradlePluginPortal()
  }
}
dependencyResolutionManagement {
  repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
  repositories {
    google()
    mavenCentral()
  }
}
rootProject.name = "MarathiCalendar2027"
include ":app"
EOF

cat <<'EOF' > "$APP_DIR/build.gradle"
plugins {
  id 'com.android.application' version '8.5.2' apply false
}
EOF

cat <<'EOF' > "$APP_DIR/gradle.properties"
org.gradle.jvmargs=-Xmx2048m
android.useAndroidX=true
EOF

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

cat <<'EOF' > "$APP_DIR/app/src/main/AndroidManifest.xml"
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET" />
  <application
    android:label="Marathi Calendar 2027"
    android:usesCleartextTraffic="true"
    android:theme="@style/Theme.AppCompat.NoActionBar">
    <activity
      android:name=".MainActivity"
      android:exported="true">
      <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
      </intent-filter>
    </activity>
  </application>
</manifest>
EOF

cat <<'EOF' > "$APP_DIR/app/src/main/res/layout/activity_main.xml"
<?xml version="1.0" encoding="utf-8"?>
<WebView xmlns:android="http://schemas.android.com/apk/res/android"
  android:id="@+id/webview"
  android:layout_width="match_parent"
  android:layout_height="match_parent" />
EOF

cat <<'EOF' > "$APP_DIR/app/src/main/java/$PKG_PATH/MainActivity.java"
package com.marathicalendar.app2027;

import android.os.Bundle;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import androidx.appcompat.app.AppCompatActivity;

public class MainActivity extends AppCompatActivity {
  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    setContentView(R.layout.activity_main);

    WebView webView = findViewById(R.id.webview);
    WebSettings settings = webView.getSettings();
    settings.setJavaScriptEnabled(true);
    settings.setDomStorageEnabled(true);
    webView.setWebViewClient(new WebViewClient());
    webView.loadUrl("file:///android_asset/index.html");
  }
}
EOF
