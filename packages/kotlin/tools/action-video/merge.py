"""Merge only verified genuine artifacts from all three expanded shards."""
import argparse,hashlib,json,os,pathlib,shutil
IDS=set(['motion-bookmark-button','motion-like-button','motion-lock-toggle','motion-mute-toggle','motion-upvote-button','motion-follow-button','motion-copy-button','motion-notification-bell'])
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
p=argparse.ArgumentParser();p.add_argument('--input',type=pathlib.Path,required=True);p.add_argument('--output',type=pathlib.Path,required=True);a=p.parse_args()
(a.output/'kotlin').mkdir(parents=True,exist_ok=True);(a.output/'diagnostics').mkdir(exist_ok=True)
entries={}
for manifest in a.input.glob('*/manifest.json'):
    for entry in json.loads(manifest.read_text())['videos']:
        cid=entry['componentId']
        assert cid in IDS and cid not in entries,cid
        assert entry['framework']=='kotlin' and entry['sourceCommit']==os.environ['GITHUB_SHA'],entry
        assert 2000<=entry['durationMs']<=7500 and entry['assertedBefore']!=entry['assertedAfter']
        assert entry['recording']['encodedBFrames']==0 and entry['recording']['maxOriginalPresentationPtsErrorMs']<=1.05
        clip=manifest.parent/entry['file']
        assert sha(clip)==entry['sha256'] and clip.stat().st_size==entry['bytes'],cid
        for suffix,hashfield in [('before','beforeSha256'),('after','afterSha256')]:
            evidence=manifest.parent/'diagnostics'/(cid+'-'+suffix+'.png')
            assert sha(evidence)==entry[hashfield],evidence
        shutil.copyfile(clip,a.output/entry['file'])
        for file in (manifest.parent/'diagnostics').glob(cid+'-*'):
            shutil.copyfile(file,a.output/'diagnostics'/file.name)
        entries[cid]=entry
assert set(entries)==IDS,f'Missing {IDS-set(entries)}; unexpected {set(entries)-IDS}'
(a.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':[entries[k] for k in sorted(entries)]},indent=2)+'\n')
print('verified',len(entries),'actual Kotlin revised component recordings')
