#!/usr/bin/env python3
"""Actual full Pixel emulator geometry: real HeroUI-matched v2 fixture, no synthetic visuals."""
import hashlib,json,os,pathlib,re,sys,time
from capture_sdk import adb,bounds,center,wait_state,screen,digest
OUT=pathlib.Path(os.environ.get('SPAN_SELECT_OUT','select-geometry'));OUT.mkdir(parents=True,exist_ok=True)
def save(name,xml):
    (OUT/(name+'.xml')).write_text(xml);p=OUT/(name+'.png');screen(p)
    return {'file':p.name,'sha256':digest(p),'xml':name+'.xml'}
def tap(b):adb('shell','input','tap',*center(b))
def main():
    size=adb('shell','wm','size'); density_text=adb('shell','wm','density')
    assert '1080x2400' in size and '420' in density_text,(size,density_text)
    adb('shell','input','keyevent','224');adb('shell','wm','dismiss-keyguard')
    adb('shell','cmd','uimode','night','no');time.sleep(1)
    for attempt in range(2):
        adb('shell','am','force-stop','dev.span.catalog')
        print(adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity','--es','fixture','motion-reference-v2'),flush=True)
        try:
            xml,before=wait_state(['Select state: Closed One'],timeout=45);break
        except RuntimeError:
            (OUT/('activity-attempt-'+str(attempt)+'.txt')).write_text(adb('shell','dumpsys','activity','activities'))
            screen(OUT/('failed-attempt-'+str(attempt)+'.png'))
            if attempt:raise
    trigger=bounds(xml,'motion select')
    initial=save('select-before',xml);tap(trigger);time.sleep(.4)
    xml,opened=wait_state(['motion option two']);one=bounds(xml,'motion option one');two=bounds(xml,'motion option two')
    panel=save('select-open',xml)
    density=float(re.findall(r'density:\s*(\d+)',adb('shell','wm','density'))[-1])/160
    geometry={'leftInsetDp':(one[0]-trigger[0])/density,'rightInsetDp':(trigger[2]-one[2])/density,
              'firstOptionGapDp':(one[1]-trigger[3])/density,'rowOneHeightDp':(one[3]-one[1])/density,
              'rowTwoHeightDp':(two[3]-two[1])/density,'rowGapDp':(two[1]-one[3])/density}
    tap(two);xml,after=wait_state(['Select state: Closed Two']);final=save('select-after',xml)
    report={'fixture':'motion-reference-v2','sourceCommit':'80897e302a349e3d28e2319f9975aecc1eaa4cff','captureHarnessCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],'apkSourceRun':'52019487903','apkSha256':'26c8349069fbc88d1b3ad44131a7f70847fff7b69c869a98a15bf2b3647b9d87',
            'referenceSourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a','density':density,'deviceSize':adb('shell','wm','size') ,
            'before':initial,'open':panel,'after':final,'actualStates':[before,opened,after],
            'triggerBoundsPx':trigger,'firstOptionBoundsPx':one,'secondOptionBoundsPx':two,'geometry':geometry,
            'sourceExpectedDp':{'leftInsetDp':12,'rightInsetDp':12,'firstOptionGapDp':20,'rowOneHeightDp':48,'rowTwoHeightDp':48,'rowGapDp':0}}
    (OUT/'manifest.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2),flush=True)
    assert abs(density-2.625)<.001 and '1080x2400' in report['deviceSize'],report
    for name,expect in report['sourceExpectedDp'].items():
        assert abs(geometry[name]-expect)<=2,(name,geometry[name],expect)
if __name__=='__main__':main()
