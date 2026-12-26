#!/usr/bin/env python3
"""Merge exact CI shard artifacts, checking paths, hashes, provenance and IDs."""
import argparse
import hashlib
import json
import shutil
from pathlib import Path

parser=argparse.ArgumentParser()
parser.add_argument("--catalog",type=Path,default=Path("catalog/components.json"))
parser.add_argument("--input",type=Path,required=True)
parser.add_argument("--output",type=Path,required=True)
args=parser.parse_args()
ids=[entry["id"] for entry in json.loads(args.catalog.read_text())["components"]]
assert len(ids)==len(set(ids))==106
videos={}
(args.output/"kotlin").mkdir(parents=True,exist_ok=True)
for manifest in sorted(args.input.glob("*/manifest.json")):
    data=json.loads(manifest.read_text())
    assert data["schemaVersion"]==1
    for entry in data["videos"]:
        key=entry["componentId"]
        assert key in ids and key not in videos
        assert entry["framework"]=="kotlin" and entry["file"]==f"kotlin/{key}.mp4"
        assert entry["device"]["platform"]=="android" and entry["device"]["simulator"] is True
        assert 2000<=entry["durationMs"]<=5000
        src=manifest.parent/entry["file"]
        blob=src.read_bytes()
        assert len(blob)==entry["bytes"] and hashlib.sha256(blob).hexdigest()==entry["sha256"]
        shutil.copyfile(src,args.output/entry["file"])
        videos[key]=entry
assert set(videos)==set(ids),f"Missing recordings: {set(ids)-set(videos)}"
assert len({entry["sourceCommit"] for entry in videos.values()})==1
assert len({entry["sourceRun"] for entry in videos.values()})==1
(args.output/"manifest.json").write_text(json.dumps({"schemaVersion":1,"videos":[videos[id] for id in ids]},indent=2)+"\n")
print(f"Verified {len(videos)} native Kotlin clips and manifest")
