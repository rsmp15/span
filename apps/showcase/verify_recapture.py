"""Guard reuse of an exact compiled native host APK for test-only recapture."""
import argparse, hashlib, json, pathlib, re, subprocess, zipfile, os
p=argparse.ArgumentParser()
p.add_argument("--mode",choices=["input","artifact","passed"],required=True)
p.add_argument("--job",type=pathlib.Path,required=True)
a=p.parse_args();job=json.loads(a.job.read_text())
source=job["apkSourceCommit"];digest=job["apkSha256"]
assert re.fullmatch("[a-f0-9]{40}",source) and re.fullmatch("[a-f0-9]{64}",digest)
for name in ("runId","apkArtifactId","sourceEvidenceArtifactId"):
    assert type(job[name]) is int and job[name]>0,(name,job.get(name))
def git(*args):return subprocess.check_output(["git",*args],text=True).strip()
assert git("rev-parse",source)==source
assert subprocess.run(["git","merge-base","--is-ancestor",source,"HEAD"]).returncode==0
changed=git("diff","--name-only",source,"HEAD").splitlines()
allowed={"apps/showcase/device_check.py","apps/showcase/verify_recapture.py","apps/showcase/recapture-job.json",
         "apps/showcase/README.md",".github/workflows/span-expo-showcase-recapture.yml"}
assert set(changed)<=allowed,("APK source changed; recapture is invalid",sorted(set(changed)-allowed))
head=git("rev-parse","HEAD")
if a.mode=="input":
    print("run_id="+str(job["runId"]))
    print("apk_artifact="+str(job["apkArtifactId"]))
    print("evidence_artifact="+str(job["sourceEvidenceArtifactId"]))
    raise SystemExit(0)
root=pathlib.Path("showcase-output");provenance=root/"provenance";apk=root/"Span-Showcase.apk"
def sha(path):
    h=hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda:stream.read(1024*1024),b""):h.update(chunk)
    return h.hexdigest()
assert sha(apk)==digest,"APK digest mismatch"
metadata=json.loads((provenance/"host-source.json").read_text())
assert metadata["hostCommit"]==source,(metadata["hostCommit"],source)
paths={"flutterPackageTree":"packages/flutter","kotlinPackageTree":"packages/kotlin","catalogBlob":"catalog/components.json","sourceSnippetsBlob":"packages/docs-web/src/snippets.json"}
for key,path in paths.items():
    assert metadata["sourceObjects"][key]==git("rev-parse",source+":"+path),(key,path)
for line in (provenance/"SHA256SUMS.txt").read_text().splitlines():
    match=re.fullmatch(r"([a-f0-9]{64})  ([A-Za-z0-9_.-]+)",line)
    assert match,line
    assert sha(provenance/match.group(2))==match.group(1),match.group(2)
with zipfile.ZipFile(apk) as z:
    names=set(z.namelist())
    assert {"lib/x86_64/libflutter.so","lib/x86_64/libapp.so","lib/x86_64/libreactnative.so","assets/index.android.bundle","AndroidManifest.xml"}<=names
context={"apkSourceCommit":source,"apkSha256":digest,"priorRunId":job["runId"],
         "apkArtifactId":job["apkArtifactId"],"originalEvidenceArtifactId":job["sourceEvidenceArtifactId"],
         "recaptureTestDriverCommit":head,"recaptureRunId":os.environ.get("GITHUB_RUN_ID"),
         "profile":"Android API36 google_apis x86_64 pixel_7, animations enabled",
         "testOnlyChanges":changed,"runtimePassed":a.mode=="passed"}
if a.mode=="passed":
    assert (root/"evidence/kotlin-runtime-registry.json").is_file(),"Required native evidence missing"
(provenance/"recapture-context.json").write_text(json.dumps(context,indent=2)+"\n")
print(json.dumps(context,indent=2))
