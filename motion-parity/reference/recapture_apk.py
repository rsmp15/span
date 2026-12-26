"""Download exact proven APK artifact if its actual build stage passed.

A downstream capture failure is distinct from native assembly. This does not
call the originating workflow green: it validates exact artifact digest/head,
actual build step result and APK bytes before a new independent capture.
"""
import hashlib,json,os,pathlib,subprocess,sys,zipfile
P=pathlib.Path
def api(path):return json.loads(subprocess.check_output(['gh','api',path]))
def main():
    spec=json.loads(P(sys.argv[1]).read_text());dest=P(sys.argv[2]);dest.mkdir(parents=True,exist_ok=True)
    repo=os.environ['GITHUB_REPOSITORY'];aid=int(spec['artifactId']);rid=int(spec['runId'])
    metadata=api(f'repos/{repo}/actions/artifacts/{aid}')
    assert metadata['id']==aid and not metadata['expired'] and metadata['digest']==spec['digest']
    assert metadata['workflow_run']['id']==rid and metadata['workflow_run']['head_sha']==spec['workflowHead']
    run=api(f'repos/{repo}/actions/runs/{rid}')
    assert run['head_sha']==spec['workflowHead'] and run['status']=='completed'
    jobs=api(f'repos/{repo}/actions/runs/{rid}/jobs?per_page=100')['jobs']
    verified=[job for job in jobs if job['name']==spec['jobName'] and any(
      step['name']==spec['buildStep'] and step['conclusion']=='success' for step in job['steps'])]
    if len(verified)!=1:raise RuntimeError('Exact originating native assembly stage not verified green')
    archive=dest/'apk.zip'
    token=os.environ['GH_TOKEN']
    subprocess.run(['curl','--fail','--silent','--show-error','--location','--retry','2','--config','-','-H','Accept: application/vnd.github+json',f'https://api.github.com/repos/{repo}/actions/artifacts/{aid}/zip','--output',str(archive)],input=f'header = "Authorization: Bearer {token}"\n',text=True,check=True)
    assert 'sha256:'+hashlib.sha256(archive.read_bytes()).hexdigest()==spec['digest']
    with zipfile.ZipFile(archive) as z:
        apks=[x for x in z.namelist() if x.endswith('.apk')]
        if len(apks)!=1:raise RuntimeError('Expected one actual native APK in verified archive')
        apk=dest/'reference.apk';apk.write_bytes(z.read(apks[0]))
    (dest/'provenance.json').write_text(json.dumps({'originatingRun':rid,'originatingRunConclusion':run['conclusion'],'originatingHead':run['head_sha'],
        'buildJob':verified[0]['id'],'apkArtifactId':aid,'archiveDigest':spec['digest'],'apkSha256':hashlib.sha256(apk.read_bytes()).hexdigest()},indent=2))
if __name__=='__main__':main()
