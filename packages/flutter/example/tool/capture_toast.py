"""Real native Flutter stack, close/reveal and outward vertical dismissal."""
import json,os,subprocess,time,re
from capture_motion_v2 import ROOT,adb,capture,wait_state,bounds,center,screen,digest,find_node
FIXTURE='toast-source-v1'
def tap(name,target,before,after):
    return capture(name,target,'tap',0,[before],[after],'default',component_id='toast',
                   transition=name,fixture=FIXTURE,source_commit=os.environ['GITHUB_SHA'])
def swipe():
    name='toast-bottom-swipe';before,b=wait_state(['Bottom notice']);b=bounds(before,'Bottom notice');x,y=center(b)
    density=adb('shell','wm','density');scale=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    y=max(b[1]+3,round(y-6*scale));y2=round(y+62*scale)
    remote='/sdcard/'+name+'.mp4';f=ROOT/(name+'.mp4')
    (ROOT/(name+'-before.xml')).write_text(before);screen(ROOT/(name+'-before.png'))
    adb('shell','rm','-f',remote)
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','5',remote])
    time.sleep(1.2);adb('shell','input','swipe',x,y,x,y2,350);rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('screenrecord failed')
    adb('pull',remote,f)
    time.sleep(.4)
    after,_=wait_state(['Toast fixture ready'])
    (ROOT/(name+'-after.xml')).write_text(after);screen(ROOT/(name+'-after.png'))
    if find_node(after,'Bottom notice') is not None:raise RuntimeError('Visible bottom notice not dismissed')
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(f)]))['streams'][0]
    data={'fixture':FIXTURE,'componentId':'toast','transition':name,'gesture':'vertical-drag','gestureDurationMs':350,'gestureStartPx':[x,y],'gestureEndPx':[x,y2],
          'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],'assertedBefore':'Bottom notice','assertedAfter':'Bottom notice absent',
          'clip':f.name,'sha256':digest(f),'widthPx':info['width'],'heightPx':info['height'],'captureMethod':'original native Android screenrecord'}
    (ROOT/(name+'.json')).write_text(json.dumps(data,indent=2));return data
adb('shell','cmd','uimode','night','no')
adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
wait_state(['Toast fixture ready'])
video=[tap('toast-enter','Show first','Toast fixture ready','First notice'),
      tap('toast-stack','Show second','First notice','Second notice'),
      tap('toast-reveal','Close toast','Second notice','First notice'),
      tap('toast-bottom-enter','Show bottom','Toast fixture ready','Bottom notice'),
      swipe()]
(ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'videos':video},indent=2))
