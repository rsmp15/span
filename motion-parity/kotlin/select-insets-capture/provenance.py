import json,os,pathlib
p=pathlib.Path('select-gallery/manifest.json');m=json.loads(p.read_text())
for v in m['videos']:
    assert v['sourceCommit']=='80897e302a349e3d28e2319f9975aecc1eaa4cff'
    v['captureHarnessCommit']=os.environ['GITHUB_SHA']
    v['apkSourceRun']='52019487903'
    v['apkSha256']='26c8349069fbc88d1b3ad44131a7f70847fff7b69c869a98a15bf2b3647b9d87'
p.write_text(json.dumps(m,indent=2)+'\n')
