"""Read authentic Android API35 screenrecord Winscope v2 native frame clocks.

Source: AOSP android-15.0.0_r1 frameworks/av/cmds/screenrecord/screenrecord.cpp,
writeWinscopeMetadata (version 2). It stores elapsedRealtimeNs for every
encoded frame in an application/octet-stream MP4 metadata track.
No arbitrary byte search or reconstruction: parse MP4 metadata track sample
tables (some ffprobe builds omit packets for unknown mett data tracks), check
packet signature/version/count/length, compare exact coded frame PTS gaps.
"""
import argparse,json,pathlib,struct,subprocess
P=pathlib.Path
MAGIC=b'#VV1NSC0PET1ME2#'
def ffprobe(path,*args):
    return json.loads(subprocess.check_output(['ffprobe','-v','error',*args,'-of','json',str(path)]))
def boxes(raw,start,end):
    pos=start
    while pos+8<=end:
        size,typ=struct.unpack_from('>I4s',raw,pos);header=8
        if size==1:
            if pos+16>end:raise ValueError('Short extended MP4 box')
            size=struct.unpack_from('>Q',raw,pos+8)[0];header=16
        elif size==0:size=end-pos
        if size<header or pos+size>end:raise ValueError('Invalid MP4 box bounds')
        yield typ,pos+header,pos+size
        pos+=size
    if pos!=end:raise ValueError('Trailing invalid MP4 box bytes')
def only(raw,start,end,typ):
    found=[(a,b) for t,a,b in boxes(raw,start,end) if t==typ]
    if len(found)!=1:raise ValueError('Expected exactly one MP4 box '+str(typ))
    return found[0]
def native_metadata_packets(raw):
    top=list(boxes(raw,0,len(raw)))
    mdat=[(a,b) for t,a,b in top if t==b'mdat']
    ma,mb=only(raw,0,len(raw),b'moov')
    tracks=[(a,b) for t,a,b in boxes(raw,ma,mb) if t==b'trak']
    for track_index,(a,b) in enumerate(tracks):
        da,db=only(raw,a,b,b'mdia')
        ha,hb=only(raw,da,db,b'hdlr')
        if hb-ha<12 or raw[ha+8:ha+12]!=b'meta':continue
        ia,ib=only(raw,da,db,b'minf');sa,sb=only(raw,ia,ib,b'stbl')
        ta,tb=only(raw,sa,sb,b'stsd')
        if tb-ta<16 or struct.unpack_from('>I',raw,ta+4)[0]!=1 or raw[ta+12:ta+16]!=b'mett':continue
        za,zb=only(raw,sa,sb,b'stsz')
        if zb-za<12:raise ValueError('Short metadata sample size table')
        sample_size,count=struct.unpack_from('>II',raw,za+4)
        if count!=1:raise ValueError('Expected one actual Winscope sample in MP4 metadata track')
        if sample_size==0:
            if zb-za!=16:raise ValueError('Invalid metadata sample size data')
            sample_size=struct.unpack_from('>I',raw,za+12)[0]
        ca,cb=only(raw,sa,sb,b'stsc')
        if cb-ca!=20 or struct.unpack_from('>IIII',raw,ca+4)!=(1,1,1,1):
            raise ValueError('Expected one metadata chunk/sample/description')
        chunks=[(t,x,y) for t,x,y in boxes(raw,sa,sb) if t in (b'stco',b'co64')]
        if len(chunks)!=1:raise ValueError('Missing metadata chunk offset table')
        t,oa,ob=chunks[0];fmt='>Q' if t==b'co64' else '>I';width=8 if t==b'co64' else 4
        if ob-oa!=8+width or struct.unpack_from('>I',raw,oa+4)[0]!=1:
            raise ValueError('Expected one actual metadata sample chunk')
        pos=struct.unpack_from(fmt,raw,oa+8)[0]
        if not any(a<=pos and pos+sample_size<=b for a,b in mdat):
            raise ValueError('Metadata sample is outside actual MP4 media data')
        yield track_index,pos,raw[pos:pos+sample_size]
def read_winscope(path):
    path=P(path)
    frames=ffprobe(path,'-select_streams','v:0','-show_frames','-show_entries','frame=best_effort_timestamp_time')['frames']
    pts=[float(f['best_effort_timestamp_time'])*1e9 for f in frames]
    if not pts or any(b<a for a,b in zip(pts,pts[1:])):raise ValueError('Missing/backward native coded PTS')
    actual=[]
    for track_index,offset_in_file,data in native_metadata_packets(path.read_bytes()):
        if not data.startswith(MAGIC):continue
        hdr=len(MAGIC)+16
        if len(data)<hdr:raise ValueError('Short actual Winscope v2 packet')
        version,offset,count=struct.unpack_from('<IqI',data,len(MAGIC))
        if version!=2 or count!=len(pts) or len(data)!=hdr+count*8:
            raise ValueError('Actual Winscope metadata/version/count/length mismatch')
        ns=list(struct.unpack_from('<'+'Q'*count,data,hdr))
        if any(b<a for a,b in zip(ns,ns[1:])):raise ValueError('Backward actual Winscope elapsed frame clock')
        residual=[abs((p-pts[0])-(n-ns[0])) for p,n in zip(pts,ns)]
        # Screenrecord MP4 uses a 90 kHz video timescale. Tolerance covers
        # rounding differences, never aligns by fitting/rescaling.
        if max(residual)>100000:raise ValueError('Winscope clock differs from coded PTS by >100 microseconds')
        actual.append({'status':'VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK','version':version,
            'metadataTrackIndex':track_index,'metadataPacketFileOffset':offset_in_file,
            'nativeFrameCount':count,'nativeFrameElapsedNs':ns,'relativePtsAgreementMaxNs':max(residual),'relativePtsAgreementLimitNs':100000,
            'nativeDuplicateClockCount':sum(a==b for a,b in zip(ns,ns[1:])),
            'realtimeToElapsedOffsetNs':offset,
            'source':'AOSP original MP4 Winscope v2 native elapsed-realtime presentation timestamps'})
    if len(actual)!=1:raise ValueError('Expected exactly one verified native Winscope v2 packet')
    return actual[0]
def main():
    p=argparse.ArgumentParser();p.add_argument('clip');p.add_argument('--out');a=p.parse_args()
    d=read_winscope(a.clip)
    if a.out:P(a.out).write_text(json.dumps(d,indent=2))
    else:print(json.dumps(d,indent=2))
if __name__=='__main__':main()
