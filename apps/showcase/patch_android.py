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
# Determine the Kotlin version already selected by RN's own Gradle catalog.
candidates=[host/"example/node_modules/@react-native/gradle-plugin/gradle/libs.versions.toml",host/"node_modules/@react-native/gradle-plugin/gradle/libs.versions.toml"]
kotlin=None
for file in candidates:
    if file.is_file():
        m=re.search(r'(?m)^kotlin\s*=\s*"([^"]+)"',file.read_text())
        if m:kotlin=m.group(1);break
if not kotlin:raise RuntimeError("Cannot find RN Gradle Kotlin version; don't guess.")
print("React Native Kotlin version:",kotlin)
root=android/"build.gradle";text=root.read_text()
if "buildscript" not in text:raise RuntimeError("Expected Expo root Gradle buildscript")
# Buildscript plugin matches RN Kotlin version. Maven repository points to actual Flutter output.
text=re.sub(r"dependencies\s*\{",lambda m:m.group(0)+f'\n        classpath("org.jetbrains.kotlin:compose-compiler-gradle-plugin:{kotlin}")',text,count=1)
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
main=app/"src/main/java"
names=list(main.rglob("MainApplication.kt"))
if len(names)!=1:raise RuntimeError(f"Expected one generated MainApplication.kt: {names}")
p=names[0];text=p.read_text()
anchor="PackageList(this).packages.apply {"
if text.count(anchor)!=1:raise RuntimeError("Generated React package anchor changed")
p.write_text(text.replace(anchor,anchor+"\n              add(dev.span.host.SpanPreviewPackage())",1))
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
