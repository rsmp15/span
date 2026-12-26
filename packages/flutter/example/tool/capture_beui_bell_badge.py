"""Actual native light/dark source badge fill, count roll and clear evidence."""
import json,os,time
from capture_motion_v2 import ROOT,adb,capture,wait_state,bounds,center,snapshot,screen
FIXTURE='beui-bell-badge-source-v1'
def actual_clip(theme,transition,label,before,after):
    expected='Theme: '+theme.title()
    wait_state([expected])
    name='bell-'+theme+'-'+transition
    meta=capture(name,label,'tap',0,[before],[after],'default',component_id='motion-notification-bell',
        transition=transition,fixture=FIXTURE,source_commit=os.environ['GITHUB_SHA'])
    # Verify actual theme state in the two original native XML snapshots.
    import xml.etree.ElementTree as ET
    for suffix in ('before','after'):
        xml=(ROOT/(name+'-'+suffix+'.xml')).read_text()
        assert any(expected in (n.get('text') or '').splitlines()+(n.get('content-desc') or '').splitlines()
                   for n in ET.fromstring(xml).iter('node')), 'Actual fixture theme marker missing'
    meta.update(theme=theme,themeBasis='actual native app theme marker in both XMLs',
      referenceSourceCommit='2398ef944a08417486b57e2882cb7d887a8b1c3e')
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2))
    return meta
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
adb('shell','am','force-stop','com.example.span_example');adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard')
adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
entries=[]
try:
    wait_state(['motion-notification-bell'],timeout=40)
    for theme in ('light','dark'):
        for transition,label,before,after in [
          ('appear','New notification','Bell state: 0','Bell state: 1'),
          ('roll-2','New notification','Bell state: 1','Bell state: 2'),
          ('roll-3','New notification','Bell state: 2','Bell state: 3'),
          ('clear','3 unread notifications','Bell state: 3','Bell state: 0'),
        ]:
            entries.append(actual_clip(theme,transition,label,before,after));(ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'videos':entries},indent=2))
        if theme=='light':
            r,_=wait_state(['Dark theme']);x,y=center(bounds(r,'Dark theme'));adb('shell','input','tap',x,y)
            wait_state(['Theme: Dark']);time.sleep(.4)
except Exception:
    try:(ROOT/'failure.xml').write_text(snapshot());screen(ROOT/'failure.png')
    except Exception:pass
    raise
