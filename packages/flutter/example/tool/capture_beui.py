"""Record eight actual gestures on the public pinned MIT beUI Native fixture."""
import json,os
os.environ.setdefault('SPAN_PARITY_OUT','motion-parity-candidate-beui')
from capture_motion_v2 import ROOT, adb, capture, wait_state

REFERENCE='2398ef944a08417486b57e2882cb7d887a8b1c3e'
SOURCE=os.environ['GITHUB_SHA']
FIXTURE='beui-motion-reference-v1'
def main():
    adb('shell','cmd','uimode','night','no')
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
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
        videos[-1]['referenceSourceCommit']=REFERENCE
        videos[-1]['fixtureTextLineHeightDp']={'heading':24.76,'state':19.43}
        (ROOT/(f'{cid}-{transition}.json')).write_text(json.dumps(videos[-1],indent=2))
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'sourceCommit':SOURCE,'videos':videos,'missing':[]},indent=2))
if __name__=='__main__':main()
