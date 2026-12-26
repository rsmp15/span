#!/usr/bin/env python3
import hashlib
import json
import os
import pathlib
import shutil
import sys
from record_native import ALL_IDS
source=pathlib.Path(sys.argv[1])
dest=pathlib.Path(sys.argv[2])
(dest/"flutter").mkdir(parents=True,exist_ok=True)
clips={}
shards=sorted(source.glob("*/manifest.json"))
assert len(shards)==4,shards
for manifest in shards:
    data=json.loads(manifest.read_text())
    assert data["schemaVersion"]==1 and data["coverage"]=="all"
    for clip in data["videos"]:
        cid=clip["componentId"]
        assert cid in ALL_IDS and cid not in clips,cid
        assert clip["sourceCommit"]==os.environ["GITHUB_SHA"]
        assert clip["file"]=="flutter/"+cid+".mp4"
        src=manifest.parent/clip["file"]
        blob=src.read_bytes()
        assert hashlib.sha256(blob).hexdigest()==clip["sha256"]
        assert len(blob)==clip["bytes"]
        assert 5000 <= clip["durationMs"] <= 7500 and clip["width"]==320 and clip["height"]==640
        shutil.copy2(src,dest/clip["file"])
        clips[cid]=clip
assert set(clips)==set(ALL_IDS) and len(clips)==106
(dest/"manifest.json").write_text(json.dumps({"schemaVersion":1,"coverage":"all","source":"native Android screenrecord of actual Flutter app","videos":[clips[c] for c in sorted(clips)]},indent=2)+"\n")
print("VERIFIED_ASSEMBLY 106 exact-head native videos")
