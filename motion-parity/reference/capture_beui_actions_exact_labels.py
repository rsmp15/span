"""Actual pinned MIT source action gestures and native state assertions."""
import json,os,subprocess
import capture_v2 as b
def main():
    b.adb('shell','input','keyevent','KEYCODE_WAKEUP')
    b.adb('shell','wm','dismiss-keyguard')
    b.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in b.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        b.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    b.adb('shell','cmd','uimode','night','no')
    print('Actual native launch',b.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    plan=[('button','Save changes','Saved'),('bookmark-button','Save','Saved'),('like-button','128, Like, 128','Liked'),
      ('follow-button','Follow','Following'),('lock-toggle','Lock','Locked'),('mute-toggle','Mute','Muted'),
      ('notification-bell','New notification','Unread 3'),('copy-button','Copy','Copied'),('upvote-button','412, Upvote, 412','Voted')]
    # Actual RN Android accessibility appends aria-valuetext to the fixture
    # label for Like/Upvote; exact observed strings from immutable prior run.
    records=[];errors=[]
    for i,(family,label,after) in enumerate(plan):
        component='motion-'+family
        try:
            b.wait_state([component])
            records.append(b.capture(component+'-activate',label,'tap',0,['Action state: Ready'],['Action state: '+after],
                'default',component_id=component,transition='activate',fixture='beui-action-source-v1',source_commit='2398ef944a08417486b57e2882cb7d887a8b1c3e'))
            if family=='notification-bell':
                records.append(b.capture(component+'-clear','3 unread notifications','tap',0,['Action state: Unread 3'],['Action state: Cleared'],
                    'default',component_id=component,transition='clear',fixture='beui-action-source-v1',source_commit='2398ef944a08417486b57e2882cb7d887a8b1c3e'))
        except (RuntimeError,subprocess.SubprocessError) as error:
            errors.append({'family':family,'error':str(error)[:500]})
        (b.ROOT/'manifest.json').write_text(json.dumps({'fixture':'beui-action-source-v1','sourceCommit':'2398ef944a08417486b57e2882cb7d887a8b1c3e','videos':records,'missing':errors},indent=2))
        if i+1<len(plan):
            xml,_=b.wait_state(['Next action demo']);x,y=b.center(b.bounds(xml,'Next action demo'));b.adb('shell','input','tap',x,y)
    if errors or len(records)!=10:raise RuntimeError('Actual source action cases incomplete '+str(errors))
if __name__=='__main__':main()
