"""Import only explicitly approved fresh actual native theme capture artifacts.
Legacy primary recordings remain independent; no recoloring, duplicate, or synthesized opposite-theme footage.
Canonical artifacts must contain source-state proof, original native samples, and exact browser-qualified VP9.
"""
import hashlib,json,pathlib,re,subprocess,tempfile,zipfile
base=pathlib.Path(__file__).resolve().parent.parent
root=base/"public/native-videos"
sources=json.loads((base/"src/native-theme-capture-sources.json").read_text())
pins=json.loads((base/"src/native-theme-capture-pins.json").read_text())
manifest=json.loads((root/"manifest.json").read_text())
campaign="native-dual-theme-rerecord-2026-12-27"
fresh=manifest.setdefault("themeVideos",[])
def sha(data):return hashlib.sha256(data).hexdigest()
def key(row):return row["framework"]+"/"+row["componentId"]+"/"+row["theme"]
def stem(row):return row["framework"]+"/"+row["componentId"]+"."+row["theme"]
def file_bytes(z,path,digest,bytes_count=None):
    assert re.fullmatch(r"[A-Za-z0-9_-]+(?:/[A-Za-z0-9_.-]+)*\.[A-Za-z0-9]+",path) and ".." not in pathlib.PurePosixPath(path).parts
    data=z.read(path);assert sha(data)==digest and (bytes_count is None or len(data)==bytes_count),path
    return data
def put(path,data):
    target=root/path;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
def verify_pin(row,pin):
    assert key(row)==pin["key"]
    assert row["theme"] in ("light","dark") and row["themeRecapture"]==pin["themeRecapture"]
    assert row["themeRecapture"]["campaign"]==campaign and row["themeRecapture"]["theme"]==row["theme"]
    assert all(row[k]==pin[k] for k in ("sourceCommit","implementationCommit","sourceRun","sha256"))
    d=row["captureDetails"];proof=row["themeRecapture"]
    assert d["beforeSha256"]==proof["beforeSha256"]==pin["beforeSha256"] and d["afterSha256"]==proof["afterSha256"]==pin["afterSha256"]
    assert row["webm"]["sha256"]==pin["webmSha256"] and row["webm"]["sourceSha256"]==row["sha256"]
    assert d["recording"]["finalFrameHoldMs"]==0 and d["recording"]["timelineScale"]==1 and d["recording"]["originalPresentationFrameCount"]>=2
    assert d.get("nativeRawCompatibility") or d.get("nativePresentationExtent")
    assert row["webm"].get("timelineVerification"),"Fresh native themes require actual per-frame source PTS qualification"
    assert row["file"]==stem(row)+".mp4" and row["webm"]["file"]==stem(row)+".webm"
    assert all(not(v["framework"]==row["framework"] and v["componentId"]==row["componentId"] and v["sha256"]==row["sha256"]) for v in manifest["videos"]),"Legacy bytes cannot count as new recording"
for source in sources:
    selected=source["componentThemeKeys"]
    assert len(selected)==len(set(selected)) and all(k in pins for k in selected)
    for k in selected:
        p=pins[k];assert int(p["artifactId"])==int(source["artifactId"]) and p["artifactSha256"]==source["artifactSha256"]
    persisted=[v for v in fresh if key(v) in selected]
    if len(persisted)==len(selected) and all(v["sha256"]==pins[key(v)]["sha256"] and v["captureDetails"]["artifactId"]==pins[key(v)]["artifactId"] for v in persisted):
        for row in persisted:
            verify_pin(row,pins[key(row)])
            for item in (row,row["webm"]):assert sha((root/item["file"]).read_bytes())==item["sha256"]
            if raw:=row["captureDetails"].get("nativeRawCompatibility"):assert sha((root/raw["sourceFile"]).read_bytes())==raw["rawSha256"]
        print("Using",len(persisted),"durably persisted actual fresh theme recordings")
        continue
    assert not persisted or source.get("replaceExisting",False)
    with tempfile.TemporaryDirectory() as temp:
        archive=pathlib.Path(temp)/"theme-capture.zip"
        with archive.open("wb") as out:subprocess.run(["gh","api",f"repos/rsmp15/span/actions/artifacts/{int(source['artifactId'])}/zip"],stdout=out,check=True)
        assert sha(archive.read_bytes())==source["artifactSha256"]
        with zipfile.ZipFile(archive) as z:
            if source.get("sourceFormat")=="swift-browser-qualified":
                rendered=z.read("browser-qualified-manifest.json");assert sha(rendered)==source["sourceManifestSha256"]
                captured=json.loads(rendered);assert not captured["mediaErrors"] and not captured["browserErrors"] and captured["schemaVersion"]==1
                actual=[]
                for original in captured["videos"]:
                    k=key(original)
                    if k not in selected:continue
                    pin=pins[k];row=json.loads(json.dumps(pin["normalizedRow"]));d=row["captureDetails"];proof=d["nativeRawCompatibility"];w=row["webm"]
                    assert all(row[x]==original[x] for x in ("componentId","framework","theme","file","sha256","bytes","durationMs","width","height","device","sourceRun","interaction"))
                    assert row["sourceCommit"]==original["captureCommit"] and row["implementationCommit"]==original["implementationSourceCommit"]
                    assert original["actualAppColorScheme"]==original["actualSimulatorAppearance"]==row["theme"]
                    assert original["evidence"]["before"]==pin["beforeEvidenceFile"] and original["evidence"]["after"]==pin["afterEvidenceFile"] and original["evidence"]["raw"]==pin["rawEvidenceFile"]
                    assert original["evidence"]["beforeSha256"]==d["beforeSha256"] and original["evidence"]["afterSha256"]==d["afterSha256"]
                    assert d["assertedBefore"]==original["assertedBefore"] and d["assertedAfter"]==original["assertedAfter"]
                    assert d["originalArtifactId"]==captured["sourceArtifactId"] and d["originalArtifactSha256"]==captured["sourceArchiveSha256"]
                    assert {k:v for k,v in proof.items() if k not in ("sourceFile","webmPresentationPtsMs","webmPresentationDurationMs")}==original["rawCompatibility"]
                    assert proof["webmPresentationPtsMs"]==original["webm"]["presentationPtsMs"] and proof["webmPresentationDurationMs"]==original["webm"]["presentationDurationMs"]
                    assert all(w[x]==original["webm"][x] for x in ("file","sha256","bytes","durationMs","codec","ssim","sourceSha256"))
                    assert w["timelineVerification"]=={"frameCount":original["webm"]["frameCount"],"maxTimestampDeltaUs":original["webm"]["maxPtsDeltaUs"]}
                    actual.append(row)
            else:
                captured=json.loads(z.read("manifest.json"))
                actual=[v for v in captured["themeVideos"] if key(v) in selected]
            assert sorted(key(v) for v in actual)==sorted(selected)
            checked=[]
            for row in actual:
                pin=pins[key(row)];verify_pin(row,pin)
                # Actual native theme/source/state screenshot bytes are separately verified by their exact pinned hashes.
                file_bytes(z,pin["beforeEvidenceFile"],pin["beforeSha256"])
                file_bytes(z,pin["afterEvidenceFile"],pin["afterSha256"])
                checked.append((row,file_bytes(z,row["file"],row["sha256"],row["bytes"]),file_bytes(z,row["webm"]["file"],row["webm"]["sha256"],row["webm"]["bytes"])))
                if raw:=row["captureDetails"].get("nativeRawCompatibility"):
                    assert raw["sourceFile"]=="raw/"+stem(row)+".mov"
                    file_bytes(z,pin.get("rawEvidenceFile",raw["sourceFile"]),raw["rawSha256"],raw["rawBytes"])
            for prior in persisted:
                assert source.get("replaceExisting",False)
                for item in [prior,prior["webm"],prior.get("thumbnail",{}).get("poster"),prior.get("thumbnail",{}).get("animation")]:
                    if item:(root/item["file"]).unlink(missing_ok=True)
                if raw:=prior["captureDetails"].get("nativeRawCompatibility"):(root/raw["sourceFile"]).unlink(missing_ok=True)
                fresh.remove(prior)
            for row,mp4,webm in checked:
                assert key(row) not in {key(v) for v in fresh}
                pin=pins[key(row)]
                row["captureDetails"]["artifactId"]=int(source["artifactId"])
                row["captureDetails"]["artifactSha256"]=source["artifactSha256"]
                row["captureDetails"]["artifactUrl"]=f"https://github.com/rsmp15/span/actions/runs/{source['artifactRun']}/artifacts/{source['artifactId']}"
                put(row["file"],mp4);put(row["webm"]["file"],webm)
                if raw:=row["captureDetails"].get("nativeRawCompatibility"):put(raw["sourceFile"],file_bytes(z,pin.get("rawEvidenceFile",raw["sourceFile"]),raw["rawSha256"],raw["rawBytes"]))
                # Static/animated thumbnails derive from each exact source clip by the existing qualified generator.
                row.pop("thumbnail",None)
                fresh.append(row)
                print("Imported fresh actual theme",key(row),row["sha256"])
assert len(fresh)==len({key(v) for v in fresh})
for a in fresh:
    assert all(not(b is not a and b["framework"]==a["framework"] and b["componentId"]==a["componentId"] and b["theme"]!=a["theme"] and b["sha256"]==a["sha256"]) for b in fresh),"Both themes must be distinct actual recordings"
(root/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
