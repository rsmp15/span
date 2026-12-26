"""Record eight actual gestures on the public pinned MIT beUI Native fixture."""
import json,os
os.environ.setdefault('SPAN_REFERENCE_OUT','motion-parity/evidence-beui')
from capture_v2 import ROOT, adb, capture, wait_state

SOURCE='2398ef944a08417486b57e2882cb7d887a8b1c3e'
FIXTURE='beui-motion-reference-v1'
def main():
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','cmd','uimode','night','no')
    print('Native launch:',adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    wait_state(['Checkbox state: Unselected'])
    plan=[
      ('motion-checkbox','select','motion beui checkbox','hold',350,['Checkbox state: Unselected'],['Checkbox state: Selected'],'default'),
      ('motion-checkbox','deselect','motion beui checkbox','hold',350,['Checkbox state: Selected'],['Checkbox state: Unselected'],'default'),
      ('motion-bouncy-accordion','expand','Motion accordion probe','tap',0,['Accordion state: Collapsed'],['Accordion state: Expanded'],'default'),
      ('motion-bouncy-accordion','collapse','Motion accordion probe','tap',0,['Accordion state: Expanded'],['Accordion state: Collapsed'],'default'),
      ('motion-add-to-cart','add','Add to cart','tap',0,['Cart state: 0'],['Cart state: 1'],'default'),
      ('motion-add-to-cart','increment','Add one','tap',0,['Cart state: 1'],['Cart state: 2'],'default'),
      ('motion-add-to-cart','decrement','Remove one','tap',0,['Cart state: 2'],['Cart state: 1'],'default'),
      ('motion-add-to-cart','remove','Remove from cart','tap',0,['Cart state: 1'],['Cart state: 0'],'default'),
    ]
    videos=[]
    for cid,transition,label,gesture,duration,before,after,variant in plan:
        videos.append(capture(f'{cid}-{transition}',label,gesture,duration,before,after,variant,
                              component_id=cid,transition=transition,fixture=FIXTURE,source_commit=SOURCE))
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'sourceCommit':SOURCE,'videos':videos,'missing':[]},indent=2))
if __name__=='__main__':main()
