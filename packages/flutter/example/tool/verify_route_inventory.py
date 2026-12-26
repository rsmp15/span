"""Verify route inventory from the actual gallery registry source."""
import json,pathlib,re
p=pathlib.Path('packages/flutter/example/lib')
ids=[]
for family in ('actions','fields','controls','containers','overlays'):
    text=(p/(family+'_demo.dart')).read_text()
    start=text.index(family+'Demos() => {');end=text.index('\n};',start)
    ids+=re.findall(r"^  '([^']+)':",text[start:end],re.M)
for path,marker,prefix in [
  (pathlib.Path('packages/flutter/lib/src/motion.dart'),'const spanMotionFamilies','motion-'),
  (p/'glass_demo.dart','const glassFamilies','glass-'),
  (p/'advanced_demo.dart','const advancedFamilies',''),
]:
    text=path.read_text();start=text.index(marker);end=text.index('];',start)
    ids += [prefix+name for name in re.findall(r"'([^']+)'",text[start:end])]
expected=json.loads((p.parent/'tool'/'component-route-ids.json').read_text())
assert len(ids)==len(set(ids))==133
assert sorted(ids)==expected,'Source gallery registry differs from capture route plan'
print('Exact actual gallery source registry IDs:',len(ids))
