"""Import explicitly reviewed Actions capture artifacts with exact SHA verification."""
import hashlib, json, pathlib, re, subprocess, tempfile, zipfile, struct
base=pathlib.Path(__file__).resolve().parent.parent
root=base/"public/native-videos"
sources=json.loads((base/"src/native-video-capture-sources.json").read_text())
pins=json.loads((base/"src/native-video-capture-pins.json").read_text())
manifest=json.loads((root/"manifest.json").read_text())
seen={(e["framework"],e["componentId"]) for e in manifest["videos"]}
def digest(data):
    return hashlib.sha256(data).hexdigest()
def frame_times(path):
    probe=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_frames","-show_entries","frame=best_effort_timestamp_time","-of","json",str(path)]))
    return [round(float(v["best_effort_timestamp_time"])*1000000) for v in probe["frames"]]
def distinct_frames(path):
    frames=subprocess.check_output(["ffmpeg","-nostdin","-v","error","-i",str(path),"-map","0:v:0","-an","-fps_mode","passthrough","-enc_time_base","1:600","-f","framemd5","-"]).decode()
    return len(set(v.split(",")[-1].strip() for v in frames.splitlines() if v and not v.startswith("#")))
def verify_native_raw_payload(raw,mp4,proof):
    assert digest(raw)==proof["rawSha256"] and digest(mp4)==proof["mp4Sha256"]
    assert len(raw)==len(mp4)==proof["rawBytes"]==proof["mp4Bytes"]
    assert raw[:20]==bytes.fromhex("0000001466747970717420200000000071742020")
    expected=bytearray(raw)
    assert proof["containerEdits"][0]["field"]=="ftyp major/compatible brand" and proof["containerEdits"][0]["offsets"]==[8,16]
    expected[8:12]=b"isom";expected[16:20]=b"isom"
    assert [e["field"] for e in proof["containerEdits"][1:]]==["mvhd duration","tkhd duration","elst duration"]
    for e in proof["containerEdits"][1:]:
        offset=e["offset"];assert 20<=offset<=len(raw)-4
        assert struct.unpack_from(">I",raw,offset)[0]==e["fromTicks"]==proof["originalMovieTicks"]
        assert e["toTicks"]==proof["nativeMediaTicks"]
        struct.pack_into(">I",expected,offset,e["toTicks"])
    assert expected==mp4,"Native sample bytes differ beyond approved container metadata"
    assert proof["allEncodedPacketPayloadHashesAndPtsDtsEqual"] is True and proof["allDecodedFramePixelHashesAndPtsEqual"] is True and proof["sameSampleTableBytes"] is True
    pts=proof["nativePtsTicks"];assert pts[0]==0 and len(pts)==proof["frameCount"] and all(a<b for a,b in zip(pts,pts[1:]))
    assert pts[-1]+proof["nativeFinalSampleDurationTicks"]==proof["nativeMediaTicks"]<proof["originalMovieTicks"]
    assert proof["sourceTimeBase"]=="1/600"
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
            if source.get("nativeRawCompatibility"):
                raw=entry["captureDetails"]["nativeRawCompatibility"]
                assert raw["rawSha256"]==expected(entry["componentId"])["rawSha256"]
                verify_native_raw_payload((root/raw["sourceFile"]).read_bytes(),(root/entry["file"]).read_bytes(),raw)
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
                if source.get("nativeRawCompatibility"):
                    assert framework=="swiftui" and entry["implementationSourceCommit"]==source["implementationCommit"]
                    raw=entry["rawCompatibility"]; e=entry["evidence"]
                    original=source["originalArtifact"];assert captured["sourceArtifactId"]==int(original["id"]) and captured["sourceArchiveSha256"]==original["sha256"]
                    assert raw["rawSha256"]==e["rawSha256"]==expected(cid)["rawSha256"] and raw["mp4Sha256"]==entry["sha256"]
                    raw_bytes=z.read(e["raw"]);verify_native_raw_payload(raw_bytes,mp4,raw)
                    assert all(digest(z.read(e[k]))==e[k+"Sha256"] for k in ("before","after"))
                    raw_file=f"raw/swiftui/{cid}.mov";raw_target=root/raw_file;raw_target.parent.mkdir(parents=True,exist_ok=True);raw_target.write_bytes(raw_bytes)
                    w=entry["webm"];webm_file=f"swiftui/{cid}.webm";assert w["file"]==webm_file and digest(z.read(webm_file))==w["sha256"] and len(z.read(webm_file))==w["bytes"] and w["sourceSha256"]==entry["sha256"] and w["ssim"]>=.97
                    (root/webm_file).write_bytes(z.read(webm_file))
                    p=frame_times(target);q=frame_times(root/webm_file);assert len(p)==len(q)==raw["frameCount"]
                    delta=max(abs(a-b) for a,b in zip(p,q));assert delta<=500
                    assert all(abs(t-round(tick*1000000/600))<=1 for t,tick in zip(p,raw["nativePtsTicks"]))
                    data["webm"]={key:w[key] for key in ("file","bytes","sha256","codec","durationMs","sourceSha256","ssim")}
                    data["webm"].update(width=data["width"],height=data["height"],purpose="smaller" if w["bytes"]<=int(data["bytes"]*.85) else "compatibility",timelineVerification={"frameCount":len(p),"maxTimestampDeltaUs":delta})
                    raw=dict(raw,sourceFile=raw_file,webmPresentationPtsMs=w["presentationPtsMs"],webmPresentationDurationMs=w["presentationDurationMs"])
                    details={"assertedBefore":entry["assertedBefore"],"assertedAfter":entry["assertedAfter"],"beforeSha256":e["beforeSha256"],"afterSha256":e["afterSha256"],"artifactId":int(source["artifactId"]),"artifactSha256":source["artifactSha256"],"artifactUrl":f"https://github.com/rsmp15/span/actions/runs/{source['artifactRun']}/artifacts/{source['artifactId']}","originalArtifactId":int(original["id"]),"originalArtifactSha256":original["sha256"],"originalArtifactUrl":f"https://github.com/rsmp15/span/actions/runs/{original['run']}/artifacts/{original['id']}","captureHarnessCommit":entry["captureCommit"],"nativeRawCompatibility":raw}
                    details["recording"]={"method":"Actual native iOS simulator AVC screen recording; metadata-only MP4 compatibility packaging preserves all original samples and timestamps","nativeSourceDurationMs":entry["durationMs"],"normalizedDurationMs":entry["durationMs"],"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct_frames(target),"encodedBFrames":raw["bFrames"],"originalPresentationFrameCount":raw["frameCount"],"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":None}
                    bounds=entry.get("gestureBoundsSourcePx")
                    if isinstance(bounds,list) and len(bounds)==4 and all(isinstance(b,(int,float)) for b in bounds) and 0<=bounds[0]<bounds[2]<=data["width"] and 0<=bounds[1]<bounds[3]<=data["height"]:details["gestureBoundsPx"]=bounds
                    if isinstance(entry.get("gestureDispatchSecondsAfterHostRecordStart"),(int,float)):details["gestureDispatchSecondsAfterHostRecordStart"]=entry["gestureDispatchSecondsAfterHostRecordStart"]
                    data["captureDetails"]=details
                    data["captureNote"]="Actual native system Liquid Glass on iPhone 16 Pro iOS 26.2. Original MOV retained; compatible MP4 changes only container metadata, with every native encoded sample, decoded pixel and PTS unchanged. No synthetic hold."
                elif recording:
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
