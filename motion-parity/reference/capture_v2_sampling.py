"""Native SDK display screenshots with actual timestamp intervals; no video synthesis."""
import csv,hashlib,io,json,os,pathlib,subprocess,time
import capture_v2 as base
P=pathlib.Path
ROOT=base.ROOT
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def sample_call(name,gesture,duration,x,y,x2,y2):
    extras={'action':'sample','id':name,'gesture':gesture,'duration':duration,'x':x,'y':y,'x2':x2,'y2':y2}
    args=['adb','shell','am','instrument','-w','-r']
    for k,v in extras.items():args+=['-e',k,str(v)]
    output=subprocess.check_output(args+['dev.span.nativecapture/.CaptureInstrumentation'],text=True,timeout=70)
    result={}
    for line in output.splitlines():
        if line.startswith('INSTRUMENTATION_RESULT: '):
            key,sep,value=line[len('INSTRUMENTATION_RESULT: '):].partition('=')
            if sep and key.startswith('span_'):result[key]=value
    if 'span_capture_error' in result or 'INSTRUMENTATION_CODE: -1' not in output:
        raise RuntimeError('Native screenshot instrumentation failed '+str(result)+' '+output[-1000:])
    return result
def read_device(path):
    if not path.startswith('files/native-samples/') or '..' in path:raise RuntimeError('Unsafe fixture sample path')
    return subprocess.check_output(['adb','exec-out','run-as','dev.span.nativecapture','cat',path],timeout=25)
def capture(case):
    name,label,gesture,duration,before_states,after_states,variant,direction=case
    before_xml,state_before=base.wait_state(before_states)
    b=base.bounds(before_xml,label);x,y=base.center(b);x2,y2=x,y
    density_info=base.adb('shell','wm','density')
    import re
    density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    track=None;visual=None
    if gesture=='drag':
        track=base.bounds(before_xml,'motion slider track')
        left,right=base.bounds(before_xml,'motion button')[::2]
        visual=[left,round(y-10*density),right,round(y+10*density)]
        effective=right-left-28*density
        if effective<=0:raise RuntimeError('Invalid actual same-width slider track')
        current=float(state_before.rsplit(' ',1)[-1]);dest=75 if direction=='right' else 25
        if b[2]-b[0]>56*density:x=round(left+14*density+current/100*effective)
        x2=round(left+14*density+dest/100*effective)
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(before_xml);base.screen(before)
    actual=sample_call(name,gesture,duration,x,y,x2,y2)
    source_dir=actual['span_sample_dir']
    downloaded_dir=ROOT/name;downloaded_dir.mkdir(parents=True,exist_ok=True)
    native_csv=read_device(source_dir+'/samples.csv')
    (downloaded_dir/'native-samples.csv').write_bytes(native_csv)
    rows=list(csv.DictReader(io.StringIO(native_csv.decode('utf-8'))))
    down=int(actual['span_touch_down_elapsed_ns']);up=int(actual['span_touch_up_elapsed_ns'])
    entries=[];prior_end=-1
    import struct
    for row in rows:
        filename=row['filename']
        if not re.fullmatch(r'sample-\d{4}\.png',filename):raise RuntimeError('Invalid screenshot filename')
        start=int(row['startElapsedNs']);end=int(row['endElapsedNs'])
        if not prior_end<=start<=end:raise RuntimeError('Non-monotonic actual screenshot interval')
        prior_end=end
        data=read_device(source_dir+'/'+filename)
        if data[:8]!=b'\x89PNG\r\n\x1a\n':raise RuntimeError('Actual screenshot is not PNG')
        w,h=struct.unpack('>II',data[16:24])
        if [w,h]!=[int(row['widthPx']),int(row['heightPx'])]:raise RuntimeError('Native screenshot geometry mismatch')
        p=downloaded_dir/filename;p.write_bytes(data)
        entries.append({'file':name+'/'+filename,'sha256':digest(p),'sampleIndex':int(row['index']),
             'startElapsedNs':start,'endElapsedNs':end,'relativeIntervalMs':[(start-down)/1e6,(end-down)/1e6],
             'widthPx':w,'heightPx':h})
    if len(entries)!=int(actual['span_sample_count']) or not entries:raise RuntimeError('Native sample count mismatch')
    # Actual screenshots must bracket the delivered gesture even when sparse.
    before_count=sum(i['endElapsedNs']<down for i in entries)
    active_count=sum(i['startElapsedNs']<=up+400_000_000 and i['endElapsedNs']>=down for i in entries)
    after_count=sum(i['startElapsedNs']>up for i in entries)
    after_xml,state_after=base.wait_state(after_states)
    (ROOT/(name+'-after.xml')).write_text(after_xml);base.screen(after)
    meta={'sampleEvidenceId':name,'componentId':name.split('-')[0],'variant':variant,'fixture':'motion-reference-v2',
          'theme':'light','reducedMotion':False,'platform':'android-emulator','density':density_info,
          'gesture':gesture,'transition':name.split('-',1)[1],'gestureDurationMs':duration,
          'gestureActualElapsedMs':int(actual['span_touch_elapsed_ms']),'nativeMoveCount':int(actual['span_touch_move_count']),
          'gestureDownElapsedNs':down,'gestureUpElapsedNs':up,'gestureBoundsPx':b,'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],
          'sliderTrackBoundsPx':track,'sliderVisualTrackBoundsPx':visual,
          'relatedBoundsBeforePx':base.support_bounds(before_xml),'relatedBoundsAfterPx':base.support_bounds(after_xml),
          'nativeSamplesAttempted':int(actual['span_sample_attempts']),'nativeSamplesDroppedByQueue':int(actual['span_sample_dropped']),
          'nativeSamplesSaved':len(entries),'samplesBeforeTouch':before_count,'samplesTouchThrough400msAfter':active_count,'samplesAfterRelease':after_count,
          'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a','sourceRun':os.environ['GITHUB_RUN_ID'],
          'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceRun':os.environ.get('SPAN_APK_SOURCE_RUN'),
          'apkSourceWorkflowHead':os.environ.get('SPAN_APK_SOURCE_HEAD'),'sdk':base.adb('shell','getprop','ro.build.version.sdk'),
          'widthPx':entries[0]['widthPx'],'heightPx':entries[0]['heightPx'],
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':state_before,'assertedAfter':state_after,
          'captureMethod':'Actual UiAutomation.takeScreenshot PNG, native elapsed-realtime timestamp interval around each read. Not a video or frame interpolation.',
          'limits':'Each interval bounds screenshot acquisition, not physical refresh timestamp. Queued-file drops recorded; no generated frames.',
          'gestureInputMethod':'Actual Android SDK MotionEvent DOWN/MOVE/UP delivered with observed native clock.',
          'samples':entries}
    (ROOT/(name+'-samples.json')).write_text(json.dumps(meta,indent=2))
    print(name,'actual sample counts before/active/after',before_count,active_count,after_count,'actual gesture milliseconds',meta['gestureActualElapsedMs'],'state',state_before,'->',state_after,flush=True)
    if not before_count or not after_count:raise RuntimeError('Native samples do not bracket touch')
    return meta
def main():
    base.adb('shell','input','keyevent','KEYCODE_WAKEUP')
    base.adb('shell','wm','dismiss-keyguard')
    base.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    base.adb('shell','cmd','uimode','night','no')
    print('Native launch:',base.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    base.wait_state(['Button state: Count 0'])
    plan=[
      ('button-press','motion button','hold',350,['Button state: Count 0'],['Button state: Count 1'],'primary',None),
      ('switch-select','motion switch','hold',350,['Switch state: Off'],['Switch state: On'],'default',None),
      ('switch-deselect','motion switch','hold',350,['Switch state: On'],['Switch state: Off'],'default',None),
      ('slider-increase','motion slider thumb','drag',400,['Slider state: 25'],['Slider state: 74','Slider state: 75','Slider state: 76'],'horizontal','right'),
      ('slider-decrease','motion slider thumb','drag',400,['Slider state: 74','Slider state: 75','Slider state: 76'],['Slider state: 24','Slider state: 25','Slider state: 26'],'horizontal','left'),
      ('tabs-long','motion tab long','tap',0,['Tabs state: Short'],['Tabs state: Longer label'],'primary',None),
      ('tabs-short','motion tab short','tap',0,['Tabs state: Longer label'],['Tabs state: Short'],'primary',None),
      ('select-open','motion select','tap',0,['Select state: Closed One'],['motion option two'],'popover',None),
      ('select-choose','motion option two','tap',0,['motion option two'],['Select state: Closed Two'],'popover',None),
    ]
    records=[]
    for case in plan:records.append(capture(case))
    (ROOT/'sample-manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2','sampleSequences':records,'missing':[],'notVideo':True},indent=2))
if __name__=='__main__':main()
