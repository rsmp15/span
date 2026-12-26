"""Actual native state-asserted action-family recordings from pinned MIT adaptations."""
import json,os
from capture_motion_v2 import ROOT,adb,capture,wait_state,bounds,center
def main():
    adb('shell','cmd','uimode','night','no')
    adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
    plan=[
      ('button','Save changes','Saved'),
      ('bookmark-button','Save','Saved'),
      ('like-button','128, Like','Liked'),
      ('follow-button','Follow','Following'),
      ('lock-toggle','Lock','Locked'),
      ('mute-toggle','Mute','Muted'),
      ('notification-bell','New notification','Unread 3'),
      ('copy-button','Copy','Copied'),
      ('upvote-button','412, Upvote','Voted'),
    ]
    videos=[]
    for i,(family,label,after) in enumerate(plan):
        component='motion-'+family;wait_state([component])
        videos.append(capture(component+'-activate',label,'tap',0,['Action state: Ready'],['Action state: '+after],
            'default',component_id=component,transition='activate',fixture='beui-action-source-v1',source_commit=os.environ['GITHUB_SHA']))
        if family=='notification-bell':
            videos.append(capture(component+'-clear','3 unread notifications','tap',0,['Action state: Unread 3'],['Action state: Cleared'],
                 'default',component_id=component,transition='clear',fixture='beui-action-source-v1',source_commit=os.environ['GITHUB_SHA']))
        (ROOT/'manifest.json').write_text(json.dumps({'fixture':'beui-action-source-v1','sourceCommit':os.environ['GITHUB_SHA'],'videos':videos},indent=2))
        if i+1<len(plan):
            r,_=wait_state(['Next action demo']);x,y=center(bounds(r,'Next action demo'));adb('shell','input','tap',x,y)
if __name__=='__main__':main()
