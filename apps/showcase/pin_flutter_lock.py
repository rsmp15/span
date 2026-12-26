"""Pin embedded Flutter hosted packages to the exact independently tested example lock."""
import argparse, hashlib, json, pathlib
import yaml
EXPECTED="4f08c60af0493167cab29f084c6f5a0258d3cf64beb542fb90a1084215087634"
p=argparse.ArgumentParser()
p.add_argument("--mode",choices=["overrides","verify"],required=True)
p.add_argument("--reference",type=pathlib.Path,required=True)
p.add_argument("--module",type=pathlib.Path,required=True)
p.add_argument("--report",type=pathlib.Path)
a=p.parse_args()
assert hashlib.sha256(a.reference.read_bytes()).hexdigest()==EXPECTED,"Reference example lock bytes differ from verified artifact"
def hosted(path):
    lock=yaml.safe_load(path.read_text())
    result={}
    for name,info in lock.get("packages",{}).items():
        if info["source"]!="hosted":continue
        description=info["description"]
        result[name]={"version":str(info["version"]),"sha256":str(description["sha256"]),"url":str(description["url"])}
        assert result[name]["url"]=="https://pub.dev",(name,result[name]["url"])
    return result
reference=hosted(a.reference)
assert {"fluid_glass","file_selector","file_selector_android"}<=set(reference), sorted(reference)
if a.mode=="overrides":
    # The module's root graph differs (span_example is a path dependency). Pin
    # every actual example hosted package by version without fabricating a
    # module lock. Unused example dev-only packages need not appear in the AAR.
    file=a.module/"pubspec_overrides.yaml"
    assert not file.exists(),"Unexpected module dependency overrides"
    file.write_text(yaml.safe_dump({"dependency_overrides":{name:info["version"] for name,info in reference.items()}},sort_keys=True))
    print(f"Pinned {len(reference)} verified hosted package versions for add-to-app resolution")
else:
    module=hosted(a.module/"pubspec.lock")
    mismatch={name:{"module":info,"verifiedExample":reference.get(name)} for name,info in module.items() if info!=reference.get(name)}
    assert {"fluid_glass","file_selector","file_selector_android"}<=set(module)
    assert not mismatch,mismatch
    report={"referenceLockSha256":EXPECTED,"embeddedLockSha256":hashlib.sha256((a.module/"pubspec.lock").read_bytes()).hexdigest(),
            "matchedHostedPackages":module,"exampleOnlyHostedPackages":sorted(set(reference)-set(module))}
    if a.report:
        a.report.parent.mkdir(parents=True,exist_ok=True);a.report.write_text(json.dumps(report,indent=2)+"\n")
    print(f"Verified {len(module)} embedded hosted package versions and content SHA256 values against exact native-verified example lock")
