"""Install native Android preview bridges into the exact Expo-prebuilt host."""
import argparse, pathlib, re, shutil, xml.etree.ElementTree as ET
p=argparse.ArgumentParser()
for name in ("host","span","aar"):p.add_argument("--"+name,type=pathlib.Path,required=True)
a=p.parse_args();host=a.host.resolve();span=a.span.resolve();aar=a.aar.resolve()
android=host/"example/android";app=android/"app";overlay=span/"apps/showcase"
# Resolve exact Flutter release Maven coordinates from the real built output.
poms=list(aar.rglob("flutter_release-*.pom"))
if len(poms)!=1:raise RuntimeError(f"Expected one flutter_release POM, got {poms}")
pom=ET.parse(poms[0]).getroot()
ns={"m":"http://maven.apache.org/POM/4.0.0"}
coord=":".join(pom.find("m:"+key,ns).text for key in ("groupId","artifactId","version"))
print("Actual Flutter module coordinate:",coord)
# Determine the baseline Kotlin/AGP versions from RN's exact Gradle catalog.
candidates=[host/"example/node_modules/@react-native/gradle-plugin/gradle/libs.versions.toml",host/"node_modules/@react-native/gradle-plugin/gradle/libs.versions.toml"]
kotlin=None;agp=None
for file in candidates:
    if file.is_file():
        catalog=file.read_text()
        m=re.search(r'(?m)^kotlin\s*=\s*"([^"]+)"',catalog)
        android_version=re.search(r'(?m)^agp\s*=\s*"([^"]+)"',catalog)
        if m and android_version:kotlin=m.group(1);agp=android_version.group(1);break
if not kotlin or not agp:raise RuntimeError("Cannot find exact RN Gradle Kotlin/AGP baseline; do not guess.")
# Exact failed host 0161073: file_selector_android AAR carries Kotlin 2.4.0 metadata.
# Expo generated root supports android.kotlinVersion override. JetBrains KGP
# 2.4.20 supports Gradle 7.6.3–9.7.0 and AGP 8.5.2–9.3.1. Use matching
# Compose compiler, do not skip metadata checks or alter the real plugin AAR.
assert (kotlin,agp)==("2.2.0","9.2.1"),("Unexpected RN toolchain",kotlin,agp)
wrapper=(android/"gradle/wrapper/gradle-wrapper.properties").read_text()
assert "gradle-9.4.1-" in wrapper,"Unexpected host Gradle wrapper"
host_kotlin="2.4.20"
props=android/"gradle.properties";property_text=props.read_text()
property_text=re.sub(r"(?m)^android\.kotlinVersion=.*\n?","",property_text)
props.write_text(property_text.rstrip()+"\n\n# Embedded Flutter plugin metadata compatibility; standard Expo override.\nandroid.kotlinVersion="+host_kotlin+"\n")
print("React Native baseline Kotlin",kotlin,"AGP",agp,"host override",host_kotlin)
# Maven repository points to actual Flutter output; Compose follows host KGP.
root=android/"build.gradle";text=root.read_text()
if "buildscript" not in text or "findProperty('android.kotlinVersion')" not in text:raise RuntimeError("Expected Expo generated Kotlin override hook")
# The selected Compose compiler precisely matches the host override.
text=re.sub(r"dependencies\s*\{",lambda m:m.group(0)+f'\n        classpath("org.jetbrains.kotlin:compose-compiler-gradle-plugin:{host_kotlin}")',text,count=1)
text+="\nallprojects { repositories { maven { url = uri('"+str(aar)+"') }; maven { url = uri('https://storage.googleapis.com/download.flutter.io') } } }\n"
root.write_text(text)
build=app/"build.gradle";text=build.read_text()
if 'apply plugin: "org.jetbrains.kotlin.android"' not in text:raise RuntimeError("Missing generated Android Kotlin plugin")
text=text.replace('apply plugin: "org.jetbrains.kotlin.android"','apply plugin: "org.jetbrains.kotlin.android"\napply plugin: "org.jetbrains.kotlin.plugin.compose"',1)
text+="""
android {
    buildFeatures { compose true }
    defaultConfig {
        minSdkVersion 24
        if (project.hasProperty("spanArm64Only")) {
            ndk { abiFilters.clear(); abiFilters "arm64-v8a" }
        }
    }
}
dependencies {
    implementation(platform("androidx.compose:compose-bom:2024.12.01"))
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-text")
    implementation("androidx.activity:activity-compose:1.10.0")
    implementation("COORD")
}
""".replace("COORD",coord)
build.write_text(text)
# FlutterEngine's automatic generated registrant is reflective. The native
# Expo release shrinker must keep the actual Android plugin/Pigeon channel.
# Direct real plugin registration in SpanPreviewPackage is also mandatory.
proguard=app/"proguard-rules.pro"
assert proguard.is_file(),"Missing generated host ProGuard configuration"
proguard.write_text(proguard.read_text()+"\n# Span embedded native plugin registration (real Flutter file_selector)\n-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }\n-keep class dev.flutter.packages.file_selector_android.** { *; }\n")
main=app/"src/main/java"
names=list(main.rglob("MainApplication.kt"))
if len(names)!=1:raise RuntimeError(f"Expected one generated MainApplication.kt: {names}")
p=names[0];text=p.read_text()
anchor="PackageList(this).packages.apply {"
if text.count(anchor)!=1:raise RuntimeError("Generated React package anchor changed")
p.write_text(text.replace(anchor,anchor+"\n              add(dev.span.host.SpanPreviewPackage())",1))
# Exact generated Activity in the prior native host had no result override.
# RN dispatches ActivityEventListeners on its ReactApplicationContext, not
# the ThemedReactContext's inherited listener set. Receive the real Android
# picker result directly, once, before forwarding all requests to Expo/RN.
activities=[f for f in main.rglob("MainActivity.kt") if "package dev.span.showcase" in f.read_text()]
if len(activities)!=1:raise RuntimeError(f"Expected one exact generated host MainActivity.kt: {activities}")
activity=activities[0];source=activity.read_text()
activity_anchor="class MainActivity : ReactActivity() {"
assert source.count(activity_anchor)==1 and "override fun onActivityResult(" not in source,"Unexpected generated MainActivity result hook"
activity_hook="""
  override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
    // The actual Flutter plugin uses Activity.startActivityForResult request 222.
    // The narrow direct bridge avoids a duplicate RN listener delivery.
    if (requestCode == dev.span.host.SpanFlutterActivityResultBridge.FILE_SELECTOR_REQUEST) {
      val handled = dev.span.host.SpanFlutterActivityResultBridge.dispatch(this, requestCode, resultCode, data)
      android.util.Log.i("SpanHost", "MainActivity picker callback request=" + requestCode + " result=" + resultCode + " handled=" + handled)
    }
    // Keep the original Expo/RN result delegate and AndroidX ActivityResultRegistry.
    super.onActivityResult(requestCode, resultCode, data)
  }
"""
activity.write_text(source.replace(activity_anchor,activity_anchor+"\n"+activity_hook,1))
native=main/"dev/span/host";native.mkdir(parents=True,exist_ok=True)
shutil.copy2(overlay/"SpanPreviewPackage.kt",native/"SpanPreviewPackage.kt")
shutil.copy2(overlay/"FocusedSpanExample.kt",native/"FocusedSpanExample.kt")
# Existing Kotlin UI library and catalog are copied exactly, not reimplemented.
for path in [span/"packages/kotlin/span/src/main/kotlin/dev/span/ui",span/"packages/kotlin/catalog/src/main/kotlin/dev/span/catalog"]:
    shutil.copytree(path,main/"dev/span"/path.name,dirs_exist_ok=True)
assets=app/"src/main/assets"
assets.mkdir(parents=True,exist_ok=True)
shutil.copytree(host/"span-native-media",assets/"span-native-videos",dirs_exist_ok=True)
flutter_notices=host/"SPAN-FLUTTER-NOTICES"
if flutter_notices.is_dir():shutil.copytree(flutter_notices,assets/"span-licenses/flutter",dirs_exist_ok=True)
for name in ("LICENSE","SPAN-NOTICE","SPAN-MOTION-LICENSE","SPAN-SOURCE-PROVENANCE.json"):
    if (host/name).is_file():shutil.copy2(host/name,assets/name)
print("Registered real FlutterView and ComposeView native surfaces; Kotlin source retained byte-for-byte.")
