"""Verify every actual native route screenshot and its source/manifest origin."""
import hashlib,json,os,pathlib
ids=json.loads(pathlib.Path('packages/flutter/example/tool/component-route-ids.json').read_text())
root=pathlib.Path(os.environ['SPAN_ROUTE_ARTIFACTS'])
source=os.environ['SPAN_SOURCE_COMMIT'];payload=os.environ['SPAN_APK_SHA']
entries=[];seen=set()
for shard in range(4):
    d=root/f'span-flutter-route-proof-{shard}'
    info=json.loads((d/'manifest.json').read_text())
    assert info['sourceCommit']==source and info['sourceRun']=='52018908399'
    assert info['shard']==shard and info['expectedIds']==ids[shard::4] and not info['errors']
    assert len(info['routes'])==len(ids[shard::4])
    for item in info['routes']:
        key=item['componentId'];assert key not in seen;seen.add(key)
        assert item['sourceCommit']==source and item['sourceApkSha256']==payload
        assert item['observedSearchValue']==key and item['rootRegistryCount']==133
        path=d/item['screenshot']['file'];data=path.read_bytes()
        assert data[:8]==b'\x89PNG\r\n\x1a\n'
        assert hashlib.sha256(data).hexdigest()==item['screenshot']['sha256']
        assert int.from_bytes(data[16:20],'big')==item['screenshot']['widthPx']
        assert int.from_bytes(data[20:24],'big')==item['screenshot']['heightPx']
        assert (d/item['routeXml']).exists()
        entries.append(dict(item,artifactName=d.name))
assert sorted(seen)==ids and len(entries)==133
out=pathlib.Path(os.environ['SPAN_ROUTE_INDEX']);out.mkdir(parents=True,exist_ok=True)
(out/'route-proof-index.json').write_text(json.dumps({'sourceCommit':source,'sourceRun':'52018908399','sourceApkSha256':payload,
  'actualNativeRoutes':133,'coverage':'Physical native gallery search and route navigation only; not per-component gesture or optical verification',
  'routes':sorted(entries,key=lambda item:item['componentId'])},indent=2))
print('Verified actual native route screenshot hashes:',len(entries))
