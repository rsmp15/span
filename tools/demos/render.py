"""Encode silent 1080p60 documentation demos directly from the v20 native recordings."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image
import sys, json, subprocess as sp, hashlib, math, bisect, os
import numpy as np
tool=Path(__file__).resolve().parent
docs=tool.parents[1]/'packages/docs-web'
root=docs/'public/native-videos'
work=Path(sys.argv[1]).resolve()
out=work/'output'
work.mkdir(exist_ok=True)
digest=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
videos=sorted(json.loads((root/'manifest.json').read_text())['videos'],key=lambda r:r['file'])
islands=set(json.loads((docs/'src/native-island-verified-shas.json').read_text()))
def setup():
    src=docs/'public/frames'
    assert digest(src/'user-iphone-bezel.png')=='58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16'
    for kind in ('normal','native'):
        bezel=Image.open(src/'user-iphone-bezel.png').convert('RGBA')
        if kind=='native':
            m=Image.open(src/'user-iphone-hardware-rim-mask.png').convert('RGBA').getchannel('A')
            bezel.paste((0,0,0,0),(0,0,1350,2760),Image.eval(m,lambda x:255-x))
        aperture=Image.open(src/('user-iphone-'+('native-island-' if kind=='native' else '')+'screen-mask.png')).convert('RGBA').getchannel('A')
        back=Image.new('RGBA',bezel.size,(244,244,244,255))
        opaque=Image.new('L',bezel.size,255)
        opaque.paste(Image.eval(aperture,lambda x:255-x),(72,69))
        back.putalpha(opaque)
        rim=Image.alpha_composite(back,bezel)
        m=rim.getchannel('A')
        assert m.getpixel((675,1380))==0 and m.getpixel((0,0))==255
        small=m.resize((675,1380),Image.Resampling.BOX).tobytes()
        (work/(kind+'.alpha')).write_bytes(m.tobytes()+small*2)
        sp.run(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1350x2760','-i','-','-pix_fmt','yuv420p','-f','rawvideo',str(work/(kind+'.rim'))],input=rim.convert('RGB').tobytes(),check=True)
    sp.run(['g++','-O3','-std=c++17',str(tool/'compose.cpp'),'-l:libyuv.so.0','-o',str(work/'compose')],check=True)

def smooth(x):
    x=max(0,min(x,1))
    return x*x*(3-2*x)
def cursor(events,t,h):
    if not events:return (0,0,0,0)
    first,last=events[0][0],events[-1]
    x,y=events[0][1:3]
    old_x,old_y=x-16 if x>32 else x+16,y+13 if y<h-24 else y-13
    previous=first-470
    opacity=smooth((t-first+480)/175)*smooth((last[0]+last[3]+305-t)/205)
    for event in events:
        at,x,y,hold=event[:4]
        start=max(previous,at-470)
        arrival=at-48
        if t<at:
            alpha=smooth((t-start)/max(1,arrival-start))
            x=old_x+(x-old_x)*alpha
            y=old_y+(y-old_y)*alpha
            break
        old_x,old_y=event[4:6] if len(event)>4 else (x,y)
        previous=at+hold
        if t<=previous:
            alpha=smooth((t-at)/hold)
            x=x+(old_x-x)*alpha
            y=y+(old_y-y)*alpha
            break
        x,y=old_x,old_y
    press=max(smooth((t-at+45)/80)*smooth((at+hold+75-t)/86) for at,_,_,hold,*_ in events)
    radius=(6.3 if h<=320 else 8.0)*(1-.21*press)
    return (x/180,y/h,radius/180,opacity)

def recipe(c,plan):
    path=work/'analysis'/Path(c['file']).with_suffix('.json')
    d=json.loads(path.read_text())
    h,pts=d['height'],d['pts']
    a=np.load(path.with_suffix('.npy'),mmap_mode='r')
    matte=int(np.median(a[0,h//10:-h//10,[2,177]]))
    # Exclude OS bars, include all UI rows seen in the source and popup transitions.
    rows=[]
    for frame in a[::max(1,len(a)//30)]:
        bg=np.median(frame[h//10:-h//10,[1,178]].reshape(-1,3),axis=0)
        diff=np.max(np.abs(frame[:,3:-3].astype('int16')-bg),axis=2)
        use=np.where((diff>9).sum(1)>=4)[0]
        rows.extend(use[(use>.052*h)&(use<.958*h)].tolist())
    if not rows: rows=[.1*h,.9*h]
    start,end=min(rows),max(rows)
    for event in plan['events']:
        y=event[2];y2=event[5] if len(event)>4 else y
        start=min(start,y-14,y2-14);end=max(end,y+14,y2+14)
    start=max(0,start-10)/h;end=min(h,end+10)/h
    sh=996*min(2622/2760,1206/2760*c['height']/c['width'])
    target=min(1.70,975/((end-start)*sh))
    offset=(.5-(end+start)/2)*sh*target
    assert 1<=target<=1.7 and (end-start)*sh*target<980
    first=plan.get('first',1800)
    count0=max(0,math.ceil((1900-first)*.06))
    count=count0+math.ceil(c['durationMs']*.06)+49
    lines=[f"{c['width']} {c['height']} {matte}"]
    for i in range(count):
        t=(i-count0)*1000/60
        k=max(0,bisect.bisect_right(pts,t+.51)-1)
        a=min(max(0,(i-60)/48),1,(count-1-i)/48)
        ease=1-(1-a)**3
        z=1+(target-1)*ease
        x,y,r,b=cursor(plan['events'],t,h)
        if b>.04:
            assert 0<x<1 and 0<y<1
            assert abs((y-.5)*sh*z+offset*ease)+r*sh*z*180/h<538,(c['file'],i,y)
        lines.append(' '.join(map(str,[k,z,offset*ease,x,y,r,b])))
    return '\n'.join(lines),dict(frames=count,lead=count0,zoom=round(target,4),offset=round(offset,3),bounds=[round(start,4),round(end,4)],matte=matte)

def encode(c):
    p=plans[c['file']]
    inp=root/c['file']
    assert digest(inp)==p['source']==c['sha256'] and not (p['marker'] and p['events'])
    dst=out/c['file']
    dst.parent.mkdir(parents=True,exist_ok=True)
    steps,stats=recipe(c,p)
    control=work/'recipes'/Path(c['file']).with_suffix('.txt')
    control.parent.mkdir(parents=True,exist_ok=True)
    # Cursor styling is independent of the position track. Include it in the cache key.
    sidecar=dst.with_suffix('.json')
    track=crosshairs.get(c['file'])
    assert not track or (p['marker'] and not p['events'] and (c['width'],c['height'])==(320,640))
    track_hash=hashlib.sha256(json.dumps(track,sort_keys=True).encode()).hexdigest() if track else None
    cursor_style='gray-808080-v1' if p['events'] else 'embedded-gray-v2' if track else None
    if dst.is_file() and control.exists() and control.read_text()==steps and sidecar.exists():
        cached=json.loads(sidecar.read_text())
        if cached.get('markerTrack')==track_hash and cached.get('cursorStyle')==cursor_style and cached.get('source')==p['source'] and cached.get('sha256')==digest(dst):
            if cached.get('marker')!=p['marker']:
                sidecar.write_text(json.dumps({**cached,'marker':p['marker']}))
            return
    if cursor_style:stats['cursorStyle']=cursor_style
    control.write_text(steps)
    name='native' if p['source'] in islands else 'normal'
    temp=dst.with_suffix('.tmp.mp4')
    dst.with_suffix('.json').unlink(missing_ok=True)
    decode=['ffmpeg','-loglevel','error','-threads','1','-i',str(inp),'-an','-vsync','0','-vf','settb=1/60,setpts=N','-pix_fmt','yuv420p','-f','rawvideo','-']
    compose=[str(work/'compose'),str(control),str(work/(name+'.rim')),str(work/(name+'.alpha'))]
    if track:
        stats.update(markerFrames=len(track),markerTrack=track_hash)
        marks=work/'marker-tracks'/Path(c['file']).with_suffix('.txt')
        marks.parent.mkdir(parents=True,exist_ok=True)
        marks.write_text(''.join(' '.join(map(str,[index,*row]))+'\n' for index,row in track.items()))
        compose.append(str(marks))
    encode=['ffmpeg','-y','-loglevel','error','-f','rawvideo','-s','960x1080','-pix_fmt','yuv420p','-r','60','-i','-','-filter_threads','1','-vf','pad=1920:1080:480:0:color=0xf4f4f4','-an','-c:v','libx264','-threads','2','-preset','veryfast','-crf','18','-g','480','-movflags','+faststart',str(temp)]
    src=sp.Popen(decode,stdout=sp.PIPE)
    comp=sp.Popen(compose,stdin=src.stdout,stdout=sp.PIPE)
    src.stdout.close()
    proc=sp.Popen(encode,stdin=comp.stdout)
    comp.stdout.close()
    result=proc.wait(),comp.wait(),src.wait()
    assert result==(0,0,0),(inp,result)
    probe=sp.check_output(['ffprobe','-v','error','-show_entries','stream=width,height,nb_frames,avg_frame_rate','-of','json',str(temp)])
    stream=json.loads(probe)['streams'][0]
    assert stream['width']==1920 and stream['height']==1080 and stream['avg_frame_rate']=='60/1' and int(stream['nb_frames'])==stats['frames']
    temp.replace(dst)
    stats.update(p,sha256=digest(dst),bytes=dst.stat().st_size)
    dst.with_suffix('.json').write_text(json.dumps(stats))
    print(c['file'],stats['frames'],stats['zoom'],stats['bytes'],flush=True)

if __name__=='__main__':
    if sys.argv[2]=='setup':setup();sys.exit()
    crosshairs=json.loads((tool/'crosshairs.json').read_text())
    plans=json.loads((tool/'cues.json').read_text())
    with ThreadPoolExecutor(int(os.getenv('JOBS','4'))) as pool:
        list(pool.map(encode,[c for c in videos if c['file'] in plans and (work/'analysis'/Path(c['file']).with_suffix('.json')).exists() and any(c['file'].startswith(k) for k in sys.argv[2:])]))
