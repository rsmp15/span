"""Import explicitly reviewed Actions capture artifacts with exact SHA verification."""
import hashlib, json, pathlib, re, subprocess, tempfile, zipfile
base=pathlib.Path(__file__).resolve().parent.parent
root=base/"public/native-videos"
sources=json.loads((base/"src/native-video-capture-sources.json").read_text())
pins=json.loads((base/"src/native-video-capture-pins.json").read_text())
manifest=json.loads((root/"manifest.json").read_text())
seen={(e["framework"],e["componentId"]) for e in manifest["videos"]}
def digest(data):
    return hashlib.sha256(data).hexdigest()
for source in sources:
    framework=source["framework"]
    assert framework in ("flutter","swiftui","kotlin")
    assert any(pin["captureCommit"]==source["captureCommit"] and pin["implementationCommit"]==source["implementationCommit"] and pin["sourceRun"]==source["sourceRun"] for pin in pins[framework])
    persisted=[e for e in manifest['videos'] if e['framework']==framework and e['componentId'] in source['componentIds']]
    if len(persisted)==len(source['componentIds']):
        for entry in persisted:
            assert entry['sourceCommit']==source['captureCommit'] and entry['implementationCommit']==source['implementationCommit'] and entry['sourceRun']==source['sourceRun']
            assert digest((root/entry['file']).read_bytes())==entry['sha256']
        print(f"Using {len(persisted)} durably persisted verified {framework} MP4s; capture artifact not required")
        continue
    assert not persisted, 'Partial durable media snapshot: explicitly repair before importing'
    aid=int(source["artifactId"])
    with tempfile.TemporaryDirectory() as temp:
        archive=pathlib.Path(temp)/"capture.zip"
        with archive.open("wb") as out:
            subprocess.run(["gh","api",f"repos/rsmp15/span/actions/artifacts/{aid}/zip"],stdout=out,check=True)
        assert digest(archive.read_bytes())==source["artifactSha256"],f"Capture ZIP SHA mismatch, {aid}"
        with zipfile.ZipFile(archive) as z:
            captured=json.loads(z.read("manifest.json"))
            actual=[entry for entry in captured["videos"] if entry["framework"]==framework]
            if source.get("selectedOnly",False):
                actual=[entry for entry in actual if entry["componentId"] in source["componentIds"]]
            assert set(e["componentId"] for e in actual)==set(source["componentIds"])
            assert len(actual)==len(source["componentIds"])
            for entry in actual:
                cid=entry["componentId"]
                assert re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*",cid)
                assert (framework,cid) not in seen
                assert entry["sourceCommit"]==source["captureCommit"]
                assert entry["sourceRun"]==source["sourceRun"]
                path=f"{framework}/{cid}.mp4"
                assert entry["file"]==path
                mp4=z.read(path)
                assert len(mp4)==entry["bytes"] and digest(mp4)==entry["sha256"]
                target=root/path
                target.parent.mkdir(parents=True,exist_ok=True)
                target.write_bytes(mp4)
                recording=entry.get("recording",{})
                data={key:entry[key] for key in ("componentId","framework","file","sourceCommit","sourceRun","device","interaction","durationMs","width","height","bytes","sha256")}
                data["device"]["platform"]=data["device"]["platform"].lower()
                data["interaction"]=source.get("interactionOverrides",{}).get(cid,data["interaction"])
                for key in ("capturedAt","theme"):
                    if key in entry:data[key]=entry[key]
                data["implementationCommit"]=source["implementationCommit"]
                if recording:
                    data["captureNote"]=recording["method"]+f"; final still hold {recording.get('finalFrameHoldMs',0)} ms."
                elif entry.get("presentation"):
                    data["captureNote"]=entry["presentation"]
                manifest["videos"].append(data)
                seen.add((framework,cid))
                print(f"Imported verified capture {path}: {len(mp4)} B, SHA256 {entry['sha256']}")
(root/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
