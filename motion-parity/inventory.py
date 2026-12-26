"""Build exhaustive provenance inventory from pinned public source trees.

This is a source index, not a frame result. Each component remains unverified
unless matched real devices and transitions are recorded with measurement
reports. Timing lines are candidates for engineering review, not parsed
execution traces. Shared helper dependencies and custom variants need review.
"""
import hashlib,json,pathlib,re,subprocess,argparse
p=argparse.ArgumentParser()
p.add_argument('--hero',required=True)
p.add_argument('--beui',required=True)
p.add_argument('--out',required=True)
a=p.parse_args()
hero=pathlib.Path(a.hero);beui=pathlib.Path(a.beui)
expected=[('heroui-native',hero,'13a45304e1996711ab0dc15f700d24d2027a5b6a','Apache-2.0'),
          ('beui-native',beui,'2398ef944a08417486b57e2882cb7d887a8b1c3e','MIT')]
for _,root,sha,_ in expected:
    actual=subprocess.check_output(['git','-C',str(root),'rev-parse','HEAD'],text=True).strip()
    if actual!=sha:raise RuntimeError(f'Source pin mismatch {root}')
catalog=json.loads(pathlib.Path('catalog/components.json').read_text())['components']
if len(catalog)!=106:raise RuntimeError('Unexpected catalog length')
aliases={
    'sub-menu':['src/components/menu','src/components/sub-menu'],
    'portal':['src/primitives/portal'],
    'theme-background':['src/helpers/internal/components/theme-background.tsx','src/helpers/internal/components/theme-background'],
    'glass-view':['src/helpers/internal/components/glass-view.tsx','src/components/glass-view'],
    'text':['src/components/typography','src/components/text','src/helpers/internal/components'],
}
pattern=re.compile(r'withTiming|withSpring|withDelay|withSequence|withRepeat|duration\s*[:(]|\.damping\(|\.stiffness\(|\.mass\(|\b(damping|stiffness|mass|easing|reduceMotion)\s*:|Easing\.|LayoutTransition|LinearTransition|Fade(In|Out)|Slide(In|Out)|Zoom(In|Out)|useAnimatedStyle|useAnimatedProps|useReducedMotion|isAllAnimationsDisabled|Gesture\.')
rows=[]
for entry in catalog:
    ident=entry['id'];is_motion=entry['family']=='motion'
    source,root,sha,license=expected[1 if is_motion else 0]
    name=ident.removeprefix('motion-') if is_motion else ident
    direct='src/components/'+name
    locations=[direct]+([] if is_motion else aliases.get(name,[]))
    existing=[]
    for loc in dict.fromkeys(locations):
        path=root/loc
        if path.is_dir():
            existing.extend(x for x in path.rglob('*') if x.suffix in ('.ts','.tsx','.js','.jsx','.css','.md'))
        elif path.is_file():existing.append(path)
    files=[]
    for file in sorted(set(existing)):
        body=file.read_bytes();lines=body.decode('utf-8',errors='replace').splitlines()
        matches=[{'line':i,'text':line.strip()} for i,line in enumerate(lines,1) if pattern.search(line)]
        files.append({'path':file.relative_to(root).as_posix(),'sha256':hashlib.sha256(body).hexdigest(),'motionLineCandidates':matches})
    rows.append({'componentId':ident,'source':source,'commit':sha,'license':license,
                 'files':files,'sourceState':'indexed' if files else 'unresolved',
                 'frameParityState':'NOT_ASSESSED','requiredEvidence':['normal-motion','reduced-motion','matched-variant','matched-gesture','actual-device-frame-report']})
path=pathlib.Path(a.out);path.parent.mkdir(parents=True,exist_ok=True)
path.write_text(json.dumps({'schemaVersion':1,'families':rows},indent=2))
print(json.dumps({'families':len(rows),'indexed':sum(x['sourceState']=='indexed' for x in rows),'unresolved':[x['componentId'] for x in rows if x['sourceState']=='unresolved'],'frameParityAssessed':0}))
