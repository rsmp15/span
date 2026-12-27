"""Require actual compiled native file selector classes/channels in embedded APK."""
import argparse, hashlib, json, pathlib, zipfile
p=argparse.ArgumentParser();p.add_argument("apk",type=pathlib.Path);p.add_argument("--report",type=pathlib.Path,required=True);p.add_argument("--arm64",action="store_true")
a=p.parse_args()
required=[
    b"Ldev/flutter/packages/file_selector_android/FileSelectorAndroidPlugin;",
    b"dev.flutter.pigeon.file_selector_android.FileSelectorApi.openFiles",
    b"dev.flutter.pigeon.file_selector_android.FileSelectorApi.openFile",
]
found=set()
with zipfile.ZipFile(a.apk) as apk:
    names=set(apk.namelist())
    dex=[n for n in names if n.startswith("classes") and n.endswith(".dex")]
    assert dex,"No actual Android DEX"
    for name in dex:
        payload=apk.read(name)
        found.update(marker for marker in required if marker in payload)
    assert set(required)<=found,("Missing actual native plugin markers", [x.decode() for x in set(required)-found])
    abi={n.split("/")[1] for n in names if n.startswith("lib/") and n.endswith(".so")}
    assert "lib/arm64-v8a/libflutter.so" in names
    if a.arm64:assert abi=={"arm64-v8a"},abi
    else:assert "lib/x86_64/libflutter.so" in names
h=hashlib.sha256()
with a.apk.open("rb") as f:
    for block in iter(lambda:f.read(1024*1024),b""):h.update(block)
report={"apk":a.apk.name,"apkSha256":h.hexdigest(),"bytes":a.apk.stat().st_size,"abi":sorted(abi),
        "actualNativePluginMarkers":sorted(x.decode() for x in found),
        "scope":"Packaged class/channel evidence only. Real document picker callback must pass emulator gate."}
a.report.parent.mkdir(parents=True,exist_ok=True);a.report.write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report))
