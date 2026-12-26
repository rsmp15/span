"""Fetch approved exact GitHub Actions artifacts and compare original native clips."""
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import zipfile
import xml.etree.ElementTree as ET

P=pathlib.Path
CLIPS=("accordion-expand","accordion-collapse","checkbox-select","checkbox-deselect")
BASE="https://api.github.com"
REPO=os.environ.get("GITHUB_REPOSITORY","rsmp15/span")

def run(*args):subprocess.run([str(x) for x in args],check=True)
def get_json(path):
    return json.loads(subprocess.check_output(["gh","api",path]))

def fetch(spec, cache):
    artifact_id=int(spec["artifactId"])
    target=cache/str(artifact_id)
    target.mkdir(parents=True,exist_ok=True)
    archive=target/"artifact.zip"
    meta=get_json(f"repos/{REPO}/actions/artifacts/{artifact_id}")
    r=meta["workflow_run"]
    assert meta["id"]==artifact_id and not meta["expired"]
    assert r["id"]==int(spec["runId"]) and r["head_sha"]==spec["workflowHead"]
    assert meta["digest"]==spec["digest"],"Artifact digest metadata mismatch"
    action=get_json(f"repos/{REPO}/actions/runs/{r['id']}")
    assert action["status"]=="completed" and action["head_sha"]==r["head_sha"],"Actual exact run is not completed/matching"
    if spec.get("diagnosticPartial"):
        assert action["conclusion"]=="failure" and spec.get("diagnosticReason"),"Only explicitly declared terminal failure allowed for separate partial diagnostic"
    else:
        assert action["conclusion"]=="success","Actual exact run not green"
    if not archive.exists():
        token=os.environ["GH_TOKEN"]
        # Curl drops authorization on a cross-host redirect by default;
        # never use --location-trusted.
        subprocess.run(["curl","--fail","--silent","--show-error","--location","--retry","2",
            "--config","-","-H","Accept: application/vnd.github+json",
            f"{BASE}/repos/{REPO}/actions/artifacts/{artifact_id}/zip","--output",str(archive)],
            input=f'header = "Authorization: Bearer {token}"\n',text=True,check=True)
    digest="sha256:"+hashlib.sha256(archive.read_bytes()).hexdigest()
    assert digest==spec["digest"],f"Downloaded archive digest mismatch {artifact_id}"
    extracted=target/"files";extracted.mkdir(exist_ok=True)
    with zipfile.ZipFile(archive) as z:
        for f in z.infolist():
            dest=(extracted/f.filename).resolve()
            assert dest==extracted.resolve() or extracted.resolve() in dest.parents,"Unsafe archive member"
        z.extractall(extracted)
    sub=spec.get('archiveSubdir')
    if sub:
        scoped=(extracted/sub).resolve()
        assert extracted.resolve() in scoped.parents and scoped.is_dir(),'Invalid declared archive profile directory'
        return scoped
    return extracted

def locate_files(root,spec,clip):
    found=list(root.rglob(clip+".json"))
    assert len(found)==1,f"Expected one metadata file for {clip}, found {len(found)}"
    path=found[0]
    m=json.loads(path.read_text())
    assert m["sourceCommit"]==spec["captureSourceCommit"]
    if spec.get("diagnosticPartial"):
        assert m.get("assertedBefore") and m.get("assertedAfter") and m.get("before") and m.get("after"),"Partial diagnostic must have actual completed per-case state and endpoint screenshots"
        if spec.get("requireRawSampleQualityGate"):
            assert m.get("rawSampleQualityGate") is True and m.get("actualFrameClockBracketsInput") is True,"Diagnostic case failed actual native clock/quality gate"
    assert str(m["sourceRun"]).rstrip("/").split("/")[-1]==str(spec["runId"])
    movie=(path.parent/m["clip"]).resolve()
    assert path.parent.resolve() in movie.parents
    assert movie.is_file() and hashlib.sha256(movie.read_bytes()).hexdigest()==m["sha256"]
    if "before" in m:
        assert hashlib.sha256((path.parent/m["before"]).read_bytes()).hexdigest()==m["beforeSha256"]
    if "after" in m:
        assert hashlib.sha256((path.parent/m["after"]).read_bytes()).hexdigest()==m["afterSha256"]
    if m.get("fixture")=="motion-toast-source-v1" and clip=="toast-auto-dismiss":
        assert m.get("timedVisibleNativeLabelObserved") is True,"Actual timed Toast visible label proof missing"
        visible=m.get("timedVisibleScreenshot")
        assert isinstance(visible,dict),"Actual timed Toast screenshot metadata missing"
        screenshot=path.parent/visible["file"]
        assert hashlib.sha256(screenshot.read_bytes()).hexdigest()==visible["sha256"],"Actual timed Toast screenshot digest mismatch"
        native_xml=screenshot.with_suffix(".xml")
        values={v for n in ET.fromstring(native_xml.read_text()).iter("node") for v in (n.get("text"),n.get("content-desc"))}
        assert "Timed notification" in values and "Toast stack: Timed" in values,"Actual timed native XML labels missing"
    return path

def main():
    config=P(sys.argv[1]);out=P(sys.argv[2]);out.mkdir(parents=True,exist_ok=True);cache=out.parent/"artifact-cache"
    spec=json.loads(config.read_text());summary={"pairs":[],"blocked":[],"limitations":"Real PTS only. Sparse comparison is not full visual/motion parity. Endpoint and region measurements are proxies, require visual review."}
    for assessment in spec["comparisons"]:
        name=assessment["name"]
        assert re.fullmatch(r"[a-z0-9-]+",name)
        ref,candidate=assessment["reference"],assessment["candidate"]
        try:
            reffiles,canfiles=fetch(ref,cache),fetch(candidate,cache)
        except Exception as err:
            summary["blocked"].append({"framework":name,"status":"EXACT_ARTIFACT_VERIFICATION_FAILED","error":str(err)[:1000]})
            (out/"summary.json").write_text(json.dumps(summary,indent=2))
            continue
        for clip in assessment.get("clips",CLIPS):
            try:
                assert re.fullmatch(r"[a-z0-9-]+",clip)
                r,c=locate_files(reffiles,ref,clip),locate_files(canfiles,candidate,clip)
                dest=out/name/clip;dest.mkdir(parents=True,exist_ok=True)
                regions=dest/"regions.json"
                fixture=json.loads(r.read_text())["fixture"]
                if fixture.startswith("motion-reference-v1"):calibration="motion-parity/calibrate.py"
                elif fixture=="motion-popup-source-v1":calibration="motion-parity/calibrate_popup.py"
                elif fixture=="beui-gesture-reference-v1":calibration="motion-parity/calibrate_beui_gestures.py"
                elif fixture=="beui-action-source-v1":calibration="motion-parity/calibrate_beui_actions.py"
                elif fixture=="beui-control-source-v1":calibration="motion-parity/calibrate_beui_controls.py"
                elif fixture=="motion-toast-source-v1":calibration="motion-parity/calibrate_toast.py"
                else:calibration="motion-parity/calibrate_v2.py"
                run(sys.executable,calibration,"--reference",r,"--candidate",c,"--out",regions)
                run(sys.executable,"motion-parity/assess.py","--reference",r,"--candidate",c,
                    "--regions",regions,"--out",dest)
                evidence=json.loads((dest/"assessment.json").read_text())
                diagnostic=bool(ref.get("diagnosticPartial") or candidate.get("diagnosticPartial"))
                if diagnostic:
                    evidence["underlyingMeasurementStatus"]=evidence["status"]
                    evidence["status"]="PARTIAL_SOURCE_RUN_DIAGNOSTIC_NOT_PARITY_CERTIFIED"
                    evidence["diagnosticPartialReason"]=ref.get("diagnosticReason") or candidate.get("diagnosticReason")
                    (dest/"assessment.json").write_text(json.dumps(evidence,indent=2))
                summary["pairs"].append({"framework":name,"clip":clip,"status":evidence["status"],
                    "referenceArtifactId":ref["artifactId"],"candidateArtifactId":candidate["artifactId"],
                    "diagnosticPartialSourceRun":diagnostic,"underlyingMeasurementStatus":evidence.get("underlyingMeasurementStatus"),
                    "diagnosticPartialReason":evidence.get("diagnosticPartialReason"),
                    "referenceHead":ref["workflowHead"],"candidateHead":candidate["workflowHead"],
                    "referenceSampleStats":evidence["referenceSampleStats"],"candidateSampleStats":evidence["candidateSampleStats"],
                    "referenceNativePtsDiagnostics":evidence["referenceMetadata"].get("nativePtsDiagnostics"),
                    "candidateNativePtsDiagnostics":evidence["candidateMetadata"].get("nativePtsDiagnostics"),
                    "nativeClockAlignmentStatus":(evidence.get("nativeClockAlignment") or {}).get("status"),
                    "nativeClockAlignmentUniquePairs":(evidence.get("nativeClockAlignment") or {}).get("uniquePairs"),
                    "globalSettleDifferenceMs":evidence.get("globalSettleDifferenceMs"),"gestureGeometryLogical":evidence.get("gestureGeometryLogical"),
                    "actualEndpointReviewSheet":evidence.get("actualEndpointReviewSheet"),"unmatchedGestureGeometryLogical":evidence.get("unmatchedGestureGeometryLogical"),"gestureTravelLogical":evidence.get("gestureTravelLogical"),
                    "metadataMismatch":evidence.get("metadataMismatch"),"referenceOnlyRegions":evidence.get("referenceOnlyRegions"),
                    "referenceCadenceWitness":{k:v for k,v in (evidence.get("referenceCadenceWitness") or {}).items() if k!="rows"},
                    "candidateCadenceWitness":{k:v for k,v in (evidence.get("candidateCadenceWitness") or {}).items() if k!="rows"},
                    "candidateOnlyRegions":evidence.get("candidateOnlyRegions"),
                    "featureStatuses":{k:{"status":f.get("status"),"uniquePairedFrames":f.get("uniquePairedFrames"),
                        "referenceActiveQuality":f.get("referenceActiveQuality"),"candidateActiveQuality":f.get("candidateActiveQuality"),
                        "minimumActiveCoverage":f.get("minimumActiveCoverage"),"actualPairReviewSheet":f.get("actualPairReviewSheet"),"referenceStateEvidence":f.get("referenceStateEvidence"),
                        "candidateStateEvidence":f.get("candidateStateEvidence"),"referenceMarkerGeometryLogical":f.get("referenceMarkerGeometryLogical"),
                        "candidateMarkerGeometryLogical":f.get("candidateMarkerGeometryLogical"),"onsetDelayAfterGlobalResponseMs":f.get("onsetDelayAfterGlobalResponseMs"),
                        "settledDelayAfterGlobalResponseMs":f.get("settledDelayAfterGlobalResponseMs")} for k,f in evidence["features"].items()}})
            except Exception as err:
                summary["blocked"].append({"framework":name,"clip":clip,"status":"ACTUAL_CASE_ASSESSMENT_BLOCKED_NOT_SCORED","error":str(err)[:1000]})
                print(name,clip,"actual case blocked",str(err)[:500],flush=True)
            finally:
                (out/"summary.json").write_text(json.dumps(summary,indent=2))
    (out/"summary.json").write_text(json.dumps(summary,indent=2))
    print(json.dumps(summary,indent=2))
    if summary["blocked"]:raise RuntimeError("One or more exact native assessment cases blocked; actual completed evidence retained separately")

if __name__=="__main__":main()
