"""Independently verify exact native source SHA and visible wider iOS island before presentation masking."""
import hashlib,json,subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageChops
root=Path(__file__).resolve().parents[1];public=root/"public"
evidence_path=public/"frames/native-island-source-evidence.json"
verified_shas=json.loads((root/"src/native-island-verified-shas.json").read_text())
evidence=json.loads(evidence_path.read_text());entries=evidence["entries"]
assert len(entries)==144 and len({x["sourceSha256"] for x in entries})==144
assert verified_shas==sorted(x["sourceSha256"] for x in entries if x["actualWiderNativeIslandVerified"] and x["sourceKind"]=="recording") and len(verified_shas)==117
actual={}
for directory,key,kind in [("native-videos","videos","recording"),("native-stills","stills","still")]:
    manifest=json.loads((public/directory/"manifest.json").read_text())
    for v in manifest[key]:
        if v["device"]["platform"]=="ios":actual[v["sha256"]]=(directory,v,kind)
assert set(actual)=={x["sourceSha256"] for x in entries}
assert sum(x["actualWiderNativeIslandVerified"] and x["sourceKind"]=="recording" for x in entries)==117
assert sum(not x["actualWiderNativeIslandVerified"] and x["sourceKind"]=="still" for x in entries)==27

def visible_wider_island(image):
    width,height=image.size;top=round(height*.10)
    r,g,b=image.crop((0,0,width,top)).split()
    high=ImageChops.lighter(ImageChops.lighter(r,g),b)
    mask=high.point([255 if x<40 else 0 for x in range(256)])
    draw=ImageDraw.Draw(mask);draw.rectangle((0,0,round(width*.18)-1,top-1),fill=0);draw.rectangle((round(width*.82),0,width-1,top-1),fill=0)
    center=(width//2,round(height*.031))
    if mask.getpixel(center)!=255:return None
    ImageDraw.floodfill(mask,center,128);component=mask.point([255 if x==128 else 0 for x in range(256)])
    x1,y1,x2,y2=component.getbbox();w=x2-x1;h=y2-y1
    if not (.22<=w/width<=.40 and .025<=h/height<=.065 and .009<=y1/height<=.028 and abs((x1+x2)/2/width-.5)<=.025 and w*1206/width>300):return None
    return {"sourceBoundingBoxPx":[x1,y1,x2,y2],"projectedApertureWidthPx":round(w*1206/width,3),"sourceIslandAreaPx":component.histogram()[255]}

def verify(row):
    directory,v,kind=actual[row["sourceSha256"]]
    file=public/directory/v["file"];raw=file.read_bytes()
    assert hashlib.sha256(raw).hexdigest()==row["sourceSha256"] and row["sourceKind"]==kind and row["componentId"]==v["componentId"] and row["sourceFile"]==directory+"/"+v["file"]
    assert (v["width"],v["height"])==(row["sourceWidth"],row["sourceHeight"])
    if kind=="recording":
        pix=subprocess.check_output(["ffmpeg","-v","error","-threads","1","-i",str(file),"-frames:v","1","-pix_fmt","rgb24","-f","rawvideo","-"])
        image=Image.frombytes("RGB",(v["width"],v["height"]),pix)
    else:
        image=Image.open(file).convert("RGB");pix=image.tobytes()
    proof=visible_wider_island(image);assert bool(proof)==row["actualWiderNativeIslandVerified"],row["componentId"]
    if proof:
        expected=row["proof"];assert expected["rawDecodedFrameIndex"]==0
        assert proof["sourceBoundingBoxPx"]==expected["sourceBoundingBoxPx"] and proof["projectedApertureWidthPx"]==expected["projectedApertureWidthPx"],(row["componentId"],proof,expected)
    return {"componentId":row["componentId"],"sourceKind":kind,"sourceSha256":row["sourceSha256"],"actualWiderNativeIslandVerified":bool(proof),"proof":proof,"independentDecodedRgbSha256":hashlib.sha256(pix).hexdigest()}
with ThreadPoolExecutor(max_workers=4) as pool:verified=list(pool.map(verify,entries))
out=root/"test-output";out.mkdir(exist_ok=True)
(out/"native-island-source-verification.json").write_text(json.dumps({"sourceEvidenceSha256":hashlib.sha256(evidence_path.read_bytes()).hexdigest(),"sourceCount":len(verified),"actualWiderNativeRecordings":sum(x["actualWiderNativeIslandVerified"] for x in verified),"retainedOwnerIslandStills":sum(x["sourceKind"]=="still" and not x["actualWiderNativeIslandVerified"] for x in verified),"rows":verified},indent=2)+"\n")
print("PASS all 117 exact full iOS original native recordings have source island wider than supplied hardware; 27 exact still exceptions keep supplied island")
