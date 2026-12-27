"""Real simctl screen PNGs, gated against measured visible text and stable actual pixels.
No image fabrication, no Flutter screenshot callbacks, no fixed route/frame acceptance."""
import base64, csv, hashlib, io, json, os, pathlib, re, shutil, subprocess, time, traceback

out = pathlib.Path(os.environ['SPAN_IOS_GLASS_OUT'])
udid = os.environ['SPAN_SIM_UDID']
bundle = os.environ['SPAN_IOS_BUNDLE_ID']
sampler = out / 'span-native-display-samples'
diag = out / 'rejected-display'
diag.mkdir(exist_ok=True)
index = []
seen = set()
def write_json(path, obj):
    pending=path.with_name(path.name+'.pending')
    pending.write_text(json.dumps(obj,indent=2))
    pending.replace(path)
def norm(s): return re.sub(r'[^a-z0-9%]+','',s.lower())
def match(lines, text, bounds=None):
    candidates=[]
    for line in lines:
        x1,y1,x2,y2=line['bounds']
        cx,cy=(x1+x2)/2,(y1+y2)/2
        if bounds is not None:
            a,b,c,d=bounds
            if not (a-.025<=cx<=c+.025 and b-.018<=cy<=d+.018):continue
        if norm(line['text'])==norm(text):return True
        candidates.append(line)
    # Sparse OCR may split one *visible* line into two same-baseline regions
    # (observed native Search: Mountains). Join only actual adjacent regions
    # within the same expected widget rectangle, preserving exact full text.
    if bounds is not None:
        for anchor in candidates:
            ay=(anchor['bounds'][1]+anchor['bounds'][3])/2
            same=sorted((l for l in candidates if abs((l['bounds'][1]+l['bounds'][3])/2-ay)<=.008),
                        key=lambda l:l['bounds'][0])
            for i in range(len(same)):
                combined=[]
                for j in range(i,len(same)):
                    if j>i and same[j]['bounds'][0]-same[j-1]['bounds'][2]>.055:break
                    combined.append(same[j]['text'])
                    if norm(' '.join(combined))==norm(text):return True
    return False
def visible(meta, req):
    lines=meta['lines']
    if not match(lines,req['title'],req['titleBounds']):return 'route title not visible within actual title bounds'
    if not match(lines,req['status'],req['statusBounds']):return 'status not visible within actual status bounds'
    if not match(lines,req['tier']):return 'optical tier not visible'
    if req['status']!='Ready' and match(lines,'Ready',req['statusBounds']):return 'previous Ready status still visible'
    if req['name']=='glass-sheet-after' and match(lines,'Choose appearance'):return 'sheet still open'
    if req['name']=='glass-menu-after' and (match(lines,'Duplicate') or match(lines,'Archive')):return 'menu still open'
    return None
def shot(path):
    subprocess.run(['xcrun','simctl','io',udid,'screenshot','--type=png',str(path)],check=True,capture_output=True,timeout=20)
    meta=json.loads(subprocess.check_output([str(sampler),str(path)],timeout=10))
    # Read the actual native PNG. Tesseract sparse text returns observed word
    # geometry. Group same native OCR lines and normalize their pixel bounds.
    result=subprocess.run(['tesseract',str(path),'stdout','--psm','11','tsv'],check=True,capture_output=True,text=True,timeout=25,
        env={**os.environ,'OMP_THREAD_LIMIT':'2'})
    groups={}
    for row in csv.DictReader(io.StringIO(result.stdout),delimiter='\t'):
        if row.get('level')!='5' or not row.get('text','').strip():continue
        key=tuple(row[k] for k in ('page_num','block_num','par_num','line_num'))
        groups.setdefault(key,[]).append(row)
    lines=[]
    for words in groups.values():
        x1=min(int(w['left']) for w in words); y1=min(int(w['top']) for w in words)
        x2=max(int(w['left'])+int(w['width']) for w in words); y2=max(int(w['top'])+int(w['height']) for w in words)
        lines.append({'text':' '.join(w['text'] for w in words),'confidence':sum(float(w['conf']) for w in words)/len(words),
            'bounds':[x1/meta['widthPx'],y1/meta['heightPx'],x2/meta['widthPx'],y2/meta['heightPx']]})
    meta['lines']=lines
    return meta
def stable(a,b):
    x=base64.b64decode(a['samples']); y=base64.b64decode(b['samples'])
    if len(x)!=len(y):return 255,1
    diff=[abs(v-w) for i,(v,w) in enumerate(zip(x,y)) if i%4!=3]
    return sum(diff)/len(diff),sum(d>12 for d in diff)/len(diff)
def accept(req):
    deadline=time.monotonic()+85
    previous=None
    trials=[]
    name=req['name']
    a=diag/(name+'-previous.png')
    b=diag/(name+'-latest.png')
    time.sleep(.4)
    while time.monotonic()<deadline:
        m=shot(b)
        reason=visible(m,req)
        delta,fraction=stable(previous,m) if previous else (255,1)
        trials.append({'utc':time.time(),'reason':reason,'meanSampleDifference':delta,'fractionSampleDifferenceOver12':fraction,
            'lines':m['lines']})
        if not reason and previous is not None and visible(previous,req) is None and delta<=.65 and fraction<=.012:
            final=out/(name+'.png')
            shutil.copyfile(b,final)
            stable_dir=out/'previous-stable-display'
            stable_dir.mkdir(exist_ok=True)
            prior=stable_dir/(name+'.png')
            shutil.copyfile(a,prior)
            raw=final.read_bytes()
            digest=hashlib.sha256(raw).hexdigest()
            if digest in seen: raise RuntimeError('Duplicate final native screenshot: '+name)
            seen.add(digest)
            return {**req,'file':final.name,'sha256':digest,'widthPx':m['widthPx'],'heightPx':m['heightPx'],
                'actualOcrLines':m['lines'],'previousActualOcrLines':previous['lines'],
                'previousStableFile':str(prior.relative_to(out)),'previousStableSha256':hashlib.sha256(prior.read_bytes()).hexdigest(),
                'meanSampleDifference':delta,'fractionSampleDifferenceOver12':fraction,
                'actualCapturedUtcEpoch':time.time(),'attempts':len(trials),'trials':trials,
                'method':'xcrun simctl io screenshot; Tesseract actual visible route/status; two native screens stable'}
        previous=m
        shutil.copyfile(b,a)
        time.sleep(.5)
    write_json(diag/(name+'-trials.json'),trials)
    raise RuntimeError(name+' actual display did not settle: '+str(trials[-1] if trials else None))
def container():
    result=subprocess.run(['xcrun','simctl','get_app_container',udid,bundle,'data'],capture_output=True,text=True)
    if result.returncode: return None
    return pathlib.Path(result.stdout.strip())/'tmp'

deadline=time.monotonic()+35*60
last=0
while time.monotonic()<deadline:
    d=container()
    request=d/'span-optical-capture-request.json' if d else None
    if request is None or not request.exists():
        time.sleep(.25); continue
    req=json.loads(request.read_text())
    seq=req['sequence']
    if seq<=last:
        time.sleep(.2);continue
    try:
        if seq!=last+1:raise RuntimeError('Nonsequential request '+str(seq))
        print('Native capture request',req,flush=True)
        item=accept(req)
        index.append(item)
        write_json(out/'native-display-index.json',index)
        write_json(d/'span-optical-capture-ack.json',{'sequence':seq,'accepted':True,'sha256':item['sha256']})
        print('Accepted native display',item['name'],item['sha256'],flush=True)
        last=seq
        for p in diag.glob(req['name']+'*.png'):p.unlink()
        if last==25:break
    except Exception as e:
        traceback.print_exc()
        write_json(d/'span-optical-capture-ack.json',{'sequence':seq,'accepted':False,'error':str(e)})
        raise
else: raise RuntimeError('Timed out awaiting native display requests')
if len(index)!=25:raise RuntimeError('Missing native display cases')
