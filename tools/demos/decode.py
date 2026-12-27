"""Decode every original frame at its presentation timestamp for shot review."""
import concurrent.futures, subprocess as sp, json, hashlib, os, sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
root=Path(__file__).resolve().parents[2]/'packages/docs-web/public/native-videos'
clips=sorted(json.loads((root/'manifest.json').read_text())['videos'],key=lambda c:c['file'])
def analyse(c):
    path=root/c['file']
    assert hashlib.sha256(path.read_bytes()).hexdigest()==c['sha256']
    dst=Path(sys.argv[1])/path.parent.name
    dst.mkdir(exist_ok=True,parents=True)
    name=dst/path.stem
    if name.with_suffix('.json').exists():return
    w=180
    h=round(w*c['height']/c['width'])
    cmd=['ffprobe','-loglevel','error','-select_streams','v:0','-show_entries','frame=best_effort_timestamp_time','-of','json',str(path)]
    t=[round(float(r['best_effort_timestamp_time'])*1000) for r in json.loads(sp.check_output(cmd))['frames']]
    cmd=['ffmpeg','-loglevel','error','-threads','1','-i',str(path),'-filter_threads','1','-vf',f'scale={w}:{h}:flags=area,settb=1/60,setpts=N','-vsync','0','-pix_fmt','rgb24','-f','rawvideo','-']
    a=np.frombuffer(sp.check_output(cmd),np.uint8).reshape(-1,h,w,3)
    assert len(t)==len(a)
    delta=np.abs(np.diff(a.astype('int16'),axis=0)).max(axis=3)
    edges=int(h*.06)
    delta[:,:edges]=0
    delta[:,-edges:]=0
    boxes=[]
    for i,x in enumerate(delta):
        y,x=np.where(x>36)
        if len(y)>=6:boxes.append([t[i+1],len(y),int(x.min()),int(y.min()),int(x.max()),int(y.max()),int(np.median(x)),int(np.median(y))])
    np.save(str(name)+'.npy',a)
    name.with_suffix('.json').write_text(json.dumps(dict(pts=t,changes=boxes,width=w,height=h)))
if __name__=='__main__':
    with concurrent.futures.ThreadPoolExecutor(5) as pool:
        for i,_ in enumerate(pool.map(analyse,[c for c in clips if len(sys.argv)==2 or c["componentId"] in sys.argv[2:]])):
            if i%50==0:print(i,flush=True)
