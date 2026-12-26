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
    def expected(cid):
        return source.get("entries",{}).get(cid,source)
    def matches(entry):
        pin=expected(entry["componentId"])
        return entry["sourceCommit"]==pin["captureCommit"] and entry["sourceRun"]==pin["sourceRun"] and ("sha256" not in pin or entry["sha256"]==pin["sha256"])
    for cid in source["componentIds"]:
        target=expected(cid)
        assert any(pin["captureCommit"]==target["captureCommit"] and pin["implementationCommit"]==source["implementationCommit"] and pin["sourceRun"]==target["sourceRun"] for pin in pins[framework])
    persisted=[e for e in manifest['videos'] if e['framework']==framework and e['componentId'] in source['componentIds']]
    if len(persisted)==len(source['componentIds']) and all(matches(entry) for entry in persisted):
        for entry in persisted:
            assert matches(entry) and entry['implementationCommit']==source['implementationCommit']
            assert digest((root/entry['file']).read_bytes())==entry['sha256']
            correction=source.get("containerCorrections",{}).get(entry["componentId"])
            details=entry.get("captureDetails",{})
            assert details.get("recording",{}).get("containerTimingCorrection")==correction, "Persisted timing correction provenance differs"
            if correction:assert details["containerCorrectionRun"]==f"https://github.com/rsmp15/span/actions/runs/{source['artifactRun']}"
            extra=expected(entry["componentId"]).get("captureEvidence",{})
            if extra:
                details=entry["captureDetails"]
                for key,value in extra.items():
                    assert key not in details or details[key]==value, "Conflicting persisted capture provenance"
                    details[key]=value
        print(f"Using {len(persisted)} durably persisted verified {framework} MP4s; capture artifact not required")
        continue
    assert not persisted or source.get('replaceExisting',False), 'Partial durable media snapshot: explicitly repair before importing'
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
            # Verify all replacement entries before touching any previously approved files.
            for entry in actual:
                cid=entry["componentId"]
                assert matches(entry)
                path=f"{framework}/{cid}.mp4"
                assert entry["file"]==path
                mp4=z.read(path)
                assert len(mp4)==entry["bytes"] and digest(mp4)==entry["sha256"]
                extra_pin=expected(cid).get("captureEvidence",{})
                assert all(entry.get(k)==value for k,value in extra_pin.items()), "Capture source APK/harness provenance mismatch: "+cid
                correction=source.get("containerCorrections",{}).get(cid)
                actual_correction=entry.get("recording",{}).get("containerTimingCorrection")
                assert actual_correction==correction, "Unapproved container timing correction: "+cid
                if correction:
                    assert correction["newSha256"]==entry["sha256"] and correction["correctedDurationMs"]==entry["durationMs"]
                    assert correction["allEncodedPacketPayloadHashesAndPtsDtsEqual"] is True and correction["allDecodedFramePixelHashesAndPtsEqual"] is True
                    assert entry["containerCorrectionRun"]==f"https://github.com/rsmp15/span/actions/runs/{source['artifactRun']}"
            for prior in persisted:
                assert source.get("replaceExisting",False)
                cid=prior["componentId"]
                assert prior["file"]==f"{framework}/{cid}.mp4"
                for suffix in (".poster.webp",".animated.webp",".webm"):
                    (root/f"{framework}/{cid}{suffix}").unlink(missing_ok=True)
                manifest["videos"].remove(prior)
                seen.remove((framework,cid))
            for entry in actual:
                cid=entry["componentId"]
                assert re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*",cid)
                assert (framework,cid) not in seen
                assert matches(entry)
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
                    if "assertedBefore" in entry and "assertedAfter" in entry:
                        # Preserve actual capture metadata and state assertions from the exact
                        # checksum-pinned source artifact. Host dispatch time is not video PTS.
                        extra={k:entry[k] for k in ("assertedBefore","assertedAfter","beforeSha256","afterSha256","gestureBoundsPx","secondaryGestureBoundsPx","gesturePathDevicePx","gestureDeviceSizePx","gestureDispatchSecondsAfterHostRecordStart") if entry.get(k) is not None}
                        extra.update(expected(cid).get("captureEvidence",{}))
                        extra["recording"]=recording
                        extra["artifactId"]=int(source["artifactId"])
                        extra["artifactSha256"]=source["artifactSha256"]
                        if "artifactRun" in source:extra["artifactUrl"]=f"https://github.com/rsmp15/span/actions/runs/{source['artifactRun']}/artifacts/{source['artifactId']}"
                        original=source.get("originalArtifact")
                        if original:
                            extra["originalArtifactId"]=int(original["id"])
                            extra["originalArtifactSha256"]=original["sha256"]
                            extra["originalArtifactUrl"]=f"https://github.com/rsmp15/span/actions/runs/{original['run']}/artifacts/{original['id']}"
                        if entry.get("containerCorrectionRun"):extra["containerCorrectionRun"]=entry["containerCorrectionRun"]
                        data["captureDetails"]=extra
                        data["captureNote"]+=f" Source capture reported {recording['nativeSourceDurationMs']} ms; delivered {entry['durationMs']} ms; timeline scale {recording['timelineScale']}; {recording['distinctDecodedFrames']} distinct decoded frames."
                elif entry.get("presentation"):
                    data["captureNote"]=entry["presentation"]
                    if entry.get("recordingBoundary"):
                        data["captureNote"]+="; "+entry["recordingBoundary"]
                    if "heldLastFrameMs" in entry:
                        data["captureNote"]+=f"; final still hold {entry['heldLastFrameMs']} ms; actual captured duration {entry.get('sourceDurationMs', entry['durationMs'])} ms."
                manifest["videos"].append(data)
                seen.add((framework,cid))
                print(f"Imported verified capture {path}: {len(mp4)} B, SHA256 {entry['sha256']}")
(root/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
