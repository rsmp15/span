"""Independent actual native PNG endpoints; no video samples or invented PTS."""
import sys,io,zipfile,json,hashlib,re,subprocess
import numpy as np
from scipy.ndimage import label as connected
from PIL import Image
IDS=[17938907091,17934080745,17935006211]
DIGESTS=["9d361365f33c5d7e381838b5ac0a736f9774bfb9f7ecb57a0dd01ca0369c33ff","c3c7d4aa5008608e78899494b222189e5870b074461b6eca3094431dd3ae8b6c","2b3e5412b2ea2eecdf0fb2c30960a9d701efdcee31826922bdc6e27c013cb9a2"]
CASES=("button-press","switch-select","switch-deselect","tabs-long","tabs-short","select-open","select-choose")
def dscale(m):
 d=m["density"];return float(d) if isinstance(d,(float,int)) else float(re.findall(r"density:\s*(\d+)",d)[-1])/160
def union(*bs):
 v=[b for b in bs if b]
 return [min(b[0] for b in v),min(b[1] for b in v),max(b[2] for b in v),max(b[3] for b in v)] if v else None
def related(m,l):return union(m.get("relatedBoundsBeforePx",{}).get(l),m.get("relatedBoundsAfterPx",{}).get(l))
def pad(b,p):return [b[0]-p,b[1]-p,b[2]+p,b[3]+p]
def regions(m):
 d=dscale(m);b=m["gestureBoundsPx"];cid=m["componentId"];out={}
 if cid=="button":out["button"]=(pad(b,2*d),[2,133,247],[255,255,255],"blue")
 elif cid=="switch":
  root=related(m,"motion switch") or b;x1,y1,x2,y2=root;cx,cy=(x1+x2)/2,(y1+y2)/2
  out["switchTrack"]=(pad(root,2*d),[2,133,247],[255,255,255],"blue")
  out["switchThumbCentralProbe"]=([cx-20*d,cy-6*d,cx+20*d,cy+6*d],[255,255,255],[235,235,236],"white")
 elif cid=="tabs":
  box=union(related(m,"motion tab short"),related(m,"motion tab long"));x1,y1,x2,y2=box
  out["tabsIndicator"]=([x1,y1+2*d,x2,y2-2*d],[255,255,255],[244,244,244],"white")
 return out
def marker(im,region,d):
 b,target,bg,kind=region;x1,y1,x2,y2=map(round,b)
 x1,y1=max(0,x1),max(0,y1);x2,y2=min(im.shape[1],x2),min(im.shape[0],y2)
 p=im[y1:y2,x1:x2].astype(np.float32);t=np.array(target,dtype=np.float32);g=np.array(bg,dtype=np.float32);v=t-g
 alpha=np.sum((p-g)*v,axis=2)/np.dot(v,v)
 residual=np.sqrt(np.mean((p-(g+alpha[...,None]*v))**2,axis=2))
 alpha=np.where((residual<25)&(alpha>.06),np.clip(alpha,0,1),0)
 r,green,blue=p[...,0],p[...,1],p[...,2]
 hue=(blue-r>18)&(blue-green>8) if kind=="blue" else ((r>247)&(green>247)&(blue>247))
 alpha=np.where(hue,alpha,0);labels,n=connected(alpha>.12,structure=np.ones((3,3),int))
 if not n:return None
 count=np.bincount(labels.ravel());count[0]=0;alpha=np.where(labels==np.argmax(count),alpha,0)
 ys,xs=np.nonzero(alpha>.12)
 if not len(xs):return None
 return {"centerXDp":round((x1+xs.mean()+.5)/d,3),"centerYDp":round((y1+ys.mean()+.5)/d,3),"widthDp":round((xs.max()-xs.min()+1)/d,3),"heightDp":round((ys.max()-ys.min()+1)/d,3),"projectedAreaDp2":round(float(alpha.sum())/(d*d),3)}
def analyze(d,artifact_id):
 idx=IDS.index(artifact_id);assert hashlib.sha256(d).hexdigest()==DIGESTS[idx]
 z=zipfile.ZipFile(io.BytesIO(d));result={"artifactId":artifact_id,"archiveSha256":DIGESTS[idx],"cases":{}}
 for case in CASES:
  n=next(x for x in z.namelist() if x.endswith(case+".json"))
  m=json.loads(z.read(n));root=n.rsplit("/",1)[0]+"/" if "/" in n else ""
  assert (m["widthPx"],m["heightPx"])==(1080,2400)
  dscale_v=dscale(m);r={"sourceCommit":m["sourceCommit"],"actualBeforeState":m["assertedBefore"],"actualAfterState":m["assertedAfter"],
       "actualGestureBoundsDp":[round(v/dscale_v,3) for v in m["gestureBoundsPx"]],"relatedBoundsBeforeDp":{k:[round(v/dscale_v,3) for v in x] for k,x in m.get("relatedBoundsBeforePx",{}).items()},"relatedBoundsAfterDp":{k:[round(v/dscale_v,3) for v in x] for k,x in m.get("relatedBoundsAfterPx",{}).items()},"screenshots":{}}
  for side in ("before","after"):
   raw=z.read(root+m[side]);assert hashlib.sha256(raw).hexdigest()==m[side+"Sha256"]
   im=np.array(Image.open(io.BytesIO(raw)).convert("RGB"));assert im.shape[:2]==(2400,1080)
   r["screenshots"][side]={"sha256":m[side+"Sha256"],"actualGeometry":{k:marker(im,reg,dscale_v) for k,reg in regions(m).items()}}
  result["cases"][case]=r
 return result
def main():
 if len(sys.argv)!=4:raise SystemExit('Supply exact RN, Flutter, Kotlin artifact ZIPs in order')
 sources=[]
 for artifact_id,arg in zip(IDS,sys.argv[1:]):
  if arg.startswith("https://"):data=subprocess.check_output(["curl","-fsSL",arg])
  else:
   with open(arg,"rb") as f:data=f.read()
  sources.append(analyze(data,artifact_id))
 print(json.dumps({"method":"Actual independently hash-verified PNG actual state endpoints; no PTS or temporal claims. Native XML/fixture bounds and projected largest connected color component. SwitchThumb central strip is a probe only, not knob diameter.", "sources":sources},indent=2))
if __name__=="__main__":main()
