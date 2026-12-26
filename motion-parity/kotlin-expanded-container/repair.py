#!/usr/bin/env python3
"""Lossless ISO-BMFF metadata correction of five exact approved actual native recordings.
No video re-encoding, no synthetic frames, no altered packet bytes or PTS/DTS.
"""
import argparse,hashlib,json,os,pathlib,shutil,struct,subprocess

EXPECTED={
 'glass-button':('f818b2aa03280ba521dfc2f5427d3f2eae25933804ceade05667b3a0ec1f7fc3',5017,5394),
 'glass-morphing-controls':('cc97bd562519d42d7e53ffe5d6c49ba64b331d9a27963a74812b4cd59b5aec59',3444,4456),
 'glass-navigation-bar':('a0dd8f79737e739a5d3011771ddda338df79274623e727778f76d82dbe38f114',3204,4058),
 'glass-sheet':('11a3affb7754325ffa8b79521aed61827b513f6e4911bef1177d7f2c295e395c',5101,7086),
 'glass-tab-bar':('d0f8facbf6fc17020c1bc8cc08b4e6722f3125ce96e9810579018cb6d9e8653e',2582,4390),
}
SOURCE='3831c7a17e81f2f476fb33d327717c20df8322b6'
def sha(data):return hashlib.sha256(data).hexdigest()
def sha_file(p):return sha(p.read_bytes())

def boxes(data):
    out=[]
    def walk(start,end,parents=()):
        p=start
        while p+8<=end:
            size,kind=struct.unpack_from('>I4s',data,p);header=8
            if size==1:size=struct.unpack_from('>Q',data,p+8)[0];header=16
            if size==0:size=end-p
            if size<header or p+size>end:raise ValueError(('invalid atom',p,size,kind))
            kind=kind.decode('latin1')
            atom=(kind,p,size,header,parents);out.append(atom)
            if kind in ('moov','trak','mdia','minf','stbl','edts'):walk(p+header,p+size,parents+(atom,))
            p+=size
        assert p==end,('atom padding unexpected',p,end)
    walk(0,len(data))
    return out

def one(atoms,kind):
    values=[a for a in atoms if a[0]==kind]
    assert len(values)==1,(kind,len(values))
    return values[0]
def payload(atom):return atom[1]+atom[3]
def mdat_hashes(data):
    return [sha(data[i+h:i+n]) for k,i,n,h,_ in boxes(data) if k=='mdat']

def patch(src,old_ms,wanted_ms):
    d=bytearray(src);atoms=boxes(d)
    mvhd=one(atoms,'mvhd');mdhd=one(atoms,'mdhd');elst=one(atoms,'elst');stts=one(atoms,'stts')
    mv=payload(mvhd);md=payload(mdhd);ed=payload(elst);o=payload(stts)
    assert all(d[x]==0 for x in (mv,md,ed,o)),'Unexpected atom version; fail closed'
    movie_timescale,movie_duration=struct.unpack_from('>II',d,mv+12)
    media_timescale,media_duration=struct.unpack_from('>II',d,md+12)
    assert movie_timescale==media_timescale==1000
    assert movie_duration==media_duration==wanted_ms
    assert struct.unpack_from('>I',d,ed+4)[0]==1
    assert struct.unpack_from('>I',d,ed+8)[0]==wanted_ms
    count=struct.unpack_from('>I',d,o+4)[0]
    rows=[struct.unpack_from('>II',d,o+8+j*8) for j in range(count)]
    original_decode=sum(c*delta for c,delta in rows)
    assert original_decode==old_ms
    increase=wanted_ms-original_decode
    assert increase>0
    final_count,final_delta=rows[-1]
    last=o+8+(count-1)*8
    # Only the final decoding sample's nominal duration extends. No actual
    # sample start time changes, no ctts changes, no new/modified mdat bytes.
    if final_count==1:
        struct.pack_into('>I',d,last+4,final_delta+increase)
    else:
        struct.pack_into('>I',d,last,final_count-1)
        struct.pack_into('>I',d,o+4,count+1)
        insert_at=last+8;growth=8
        # Grow parent atom sizes; offset absolute media chunks after insertion.
        for k,i,n,h,_ in stts[4]+(stts,):
            assert h==8,'Unexpected extended atom size; fail closed'
            struct.pack_into('>I',d,i,n+growth)
        for k,i,n,h,_ in atoms:
            if k in ('stco','co64'):
                off=i+h;entries=struct.unpack_from('>I',d,off+4)[0]
                fmt='>I' if k=='stco' else '>Q';stride=4 if k=='stco' else 8
                for j in range(entries):
                    pos=off+8+j*stride
                    old=struct.unpack_from(fmt,d,pos)[0]
                    if old>=insert_at:struct.pack_into(fmt,d,pos,old+growth)
        d[insert_at:insert_at]=struct.pack('>II',1,final_delta+increase)
    corrected=bytes(d)
    assert mdat_hashes(src)==mdat_hashes(corrected),'Encoded media payload changed'
    return corrected,{'oldFinalDecodeSampleDeltaMs':final_delta,'newFinalDecodeSampleDeltaMs':final_delta+increase,'sttsRowSplit':final_count>1}

def audit(path):
    data=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_format','-show_packets','-show_frames','-show_data_hash','sha256','-of','json',str(path)]))
    packets_and_frames=data['packets_and_frames']
    packets=[(x['pts'],x['dts'],x['data_hash']) for x in packets_and_frames if x.get('type')=='packet']
    frames=[x for x in packets_and_frames if x.get('type')=='frame']
    pts=[x['best_effort_timestamp'] for x in frames]
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-map','0:v:0','-fps_mode','passthrough','-f','framemd5','-']).decode()
    pixels=[l.rsplit(',',1)[-1].strip() for l in raw.splitlines() if l and not l.startswith('#')]
    assert len(pts)==len(pixels)==len(packets)
    stream=data['streams'][0]
    return {'formatMs':round(float(data['format']['duration'])*1000),
            'streamMs':round(float(stream['duration'])*1000),
            'pts':pts,'packets':packets,'pixels':pixels,'stream':{k:stream.get(k) for k in ('codec_name','profile','codec_tag_string','pix_fmt','width','height','time_base','has_b_frames')}}
def main():
    p=argparse.ArgumentParser();p.add_argument('--input',type=pathlib.Path,required=True);p.add_argument('--output',type=pathlib.Path,required=True);a=p.parse_args()
    manifest=json.loads((a.input/'manifest.json').read_text())
    assert len(manifest['videos'])==len({x['componentId'] for x in manifest['videos']})==27
    shutil.copytree(a.input,a.output,dirs_exist_ok=False)
    notes={}
    for entry in manifest['videos']:
        cid=entry['componentId'];src=a.input/entry['file'];dst=a.output/entry['file']
        assert entry['sourceCommit']==SOURCE and src.stat().st_size==entry['bytes'] and sha_file(src)==entry['sha256']
        for which in ('before','after'):
            assert sha_file(a.input/'diagnostics'/(cid+'-'+which+'.png'))==entry[which+'Sha256']
        if cid not in EXPECTED:
            assert sha_file(dst)==entry['sha256']
            continue
        orig_sha,old_ms,wanted_ms=EXPECTED[cid]
        assert entry['sha256']==orig_sha and entry['durationMs']==old_ms
        before=audit(src)
        assert before['formatMs']==before['streamMs']==old_ms
        corrected,deltas=patch(src.read_bytes(),old_ms,wanted_ms)
        dst.write_bytes(corrected)
        after=audit(dst)
        assert after['formatMs']==after['streamMs']==wanted_ms
        for key in ('pts','packets','pixels','stream'):
            assert before[key]==after[key],f'{cid}: actual {key} changed'
        new_sha=sha_file(dst)
        metadata=dict(originalSha256=orig_sha,originalDurationMs=old_ms,correctedDurationMs=wanted_ms,newSha256=new_sha,
                    method='ISO-BMFF final stts decode-duration metadata correction to existing mvhd presentation extent; no re-encoding',
                    allEncodedPacketPayloadHashesAndPtsDtsEqual=True,allDecodedFramePixelHashesAndPtsEqual=True,
                    frameCount=len(before['pts']),**deltas)
        entry['sha256']=new_sha;entry['bytes']=dst.stat().st_size;entry['durationMs']=wanted_ms
        entry['recording']['normalizedDurationMs']=wanted_ms
        entry['recording']['containerTimingCorrection']=metadata
        entry['containerCorrectionRun']=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
        notes[cid]=metadata
        print(cid,json.dumps(metadata),flush=True)
    assert set(notes)==set(EXPECTED)
    (a.output/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    (a.output/'container-timing-audit.json').write_text(json.dumps(dict(inputArtifactId=17935416876,inputZipSha256='eede6e23f6c1cb0bb6fe96fd38c713bb689b9d9463d0d12fefa847fcd5424d98',
        sourceCommit=SOURCE,unchangedFiles=22,correctedTimingOnly=notes),indent=2)+'\n')
    print('Verified 27 actual source clips, 22 byte-for-byte unchanged; 5 corrected container metadata only and all packet/frame timestamps/pixels identical.')
if __name__=='__main__':main()
