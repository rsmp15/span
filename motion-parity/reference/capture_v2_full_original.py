"""Original full-profile actual RN v2 native ADB input recapture.
Use exact source APK from the proven assembly step, not revised controls.
No hold->tap fallback; failed gestures/media are explicitly retained.
"""
import json,os,subprocess
import capture_v2 as b
def main():
    b.adb('shell','input','keyevent','KEYCODE_WAKEUP')
    b.adb('shell','wm','dismiss-keyguard')
    b.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in b.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        b.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    b.adb('shell','cmd','uimode','night','no')
    print('Native source launch:',b.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    plan=[
      ('button-press','motion button','hold',350,['Button state: Count 0'],['Button state: Count 1'],'primary',None),
      ('switch-select','motion switch','hold',350,['Switch state: Off'],['Switch state: On'],'default',None),
      ('switch-deselect','motion switch','hold',350,['Switch state: On'],['Switch state: Off'],'default',None),
      ('tabs-long','motion tab long','tap',0,['Tabs state: Short'],['Tabs state: Longer label'],'primary',None),
      ('tabs-short','motion tab short','tap',0,['Tabs state: Longer label'],['Tabs state: Short'],'primary',None),
      ('select-open','motion select','tap',0,['Select state: Closed One'],['motion option two'],'popover',None),
      ('select-choose','motion option two','tap',0,['motion option two'],['Select state: Closed Two'],'popover',None),
      ('slider-increase','motion slider thumb','drag',400,['Slider state: 25'],['Slider state: 74','Slider state: 75','Slider state: 76'],'horizontal','right'),
      ('slider-decrease','motion slider thumb','drag',400,['Slider state: 74','Slider state: 75','Slider state: 76'],['Slider state: 24','Slider state: 25','Slider state: 26'],'horizontal','left')]
    records=[];missing=[]
    for case in plan:
        try:records.append(b.capture(*case))
        except (RuntimeError,subprocess.SubprocessError) as err:
            missing.append({'id':case[0],'error':str(err)[:500]})
            for suffix in ('state.xml','screen.png'):
                f=b.ROOT/('failure-'+suffix)
                if f.is_file():f.rename(b.ROOT/(case[0]+'-failed-'+suffix))
        (b.ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2','profile':'native-full-original-adb','videos':records,'missing':missing},indent=2))
    if missing:raise RuntimeError('Actual source cases incomplete '+str(missing))
if __name__=='__main__':main()
