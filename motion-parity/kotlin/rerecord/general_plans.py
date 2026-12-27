"""Actual source-catalog plans. State labels are read from native hierarchy, never generated."""
import re,time
import native_capture as n

# Each spec: target, gesture, state evidence type, actual observed label/value, expected result, optional argument.
S={
 'alert':('×','tap','presence','Success','absent'),
 'avatar':('','present','title','','visible'),
 'bottom-sheet':('Open bottom sheet','tap','presence','Choose action','present'),
 'card':('Action 0','tap','presence','Action 1','present'),
 'chip':('×','tap','presence','Dismissible','absent'),
 'close-button':('×','tap','presence','×','absent'),
 'control-field':('switch','tap','checked','switch','Checked'),
 'description':('','present','title','','visible'),
 'dialog':('Open dialog','tap','presence','Confirm deletion','present'),
 'field-error':('EditText','type','presence','Please enter a value','absent','Filled'),
 'glass-view':('','present','title','','visible'),
 'input':('EditText','type','edit','', 'Maya','Maya'),
 'input-group':('EditText','type','edit','','maya','maya'),
 'input-otp':('EditText','type','otp','','123456','123456'),
 'label':('EditText','type','edit','','Maya','Maya'),
 'link-button':('Open resource','tap','prefix','Clicks:','Clicks: 1'),
 'list-group':('Express','tap','prefix','Selected:','Selected: express'),
 'menu':('Open menu','two-taps','prefix','Selected:','Selected: express','Express'),
 'popover':('Show details','reopen','presence','Anchored details','present','Close'),
 'portal':('Open portal','tap','presence','Portal content','present'),
 'pressable-feedback':('Press me','tap','prefix','Clicks:','Clicks: 1'),
 'radio':('Default radio','tap','prefix','Radio:','Radio: On'),
 'scroll-shadow':('scroll','scroll','scroll','','later'),
 'search-field':('EditText','type','presence','Standard','absent','Express'),
 'separator':('','present','title','','visible'),
 'skeleton':('','present','title','','visible'),
 'skeleton-group':('','present','title','','visible'),
 'spinner':('','present','title','','visible'),
 'sub-menu':('Share','two-taps','presence','express','present','Express'),
 'surface':('','present','title','','visible'),
 'tag-group':('Add tag','tap','presence','Tag 3','present'),
 'text':('','present','title','','visible'),
 'text-area':('EditText','type','edit','','Hello','Hello'),
 'text-field':('EditText','type','presence','Enter a valid email','present','invalid'),
 'theme-background':('','present','title','','visible'),
 'toast':('Show toast','toast-three','prefix','Toasts:','Toasts: 3'),

 'motion-add-to-cart':('Add to cart','tap','presence','Remove from cart','present'),
 'motion-agent-activity':('Finish','tap','presence','Activity complete','present'),
 'motion-alert':('×','tap','presence','Changes saved','absent'),
 'motion-animated-badge':('Change status','tap','presence','Synced','present'),
 'motion-approval-card':('Approve','tap','presence','approved','present'),
 'motion-avatar-group':('+2','tap','presence','Alex','present'),
 'motion-before-after':('Before and after','slider','visual','','visible'),
 'motion-bookmark-button':('Save','tap','prefix','Saved:','Saved: Yes'),
 'motion-bottom-sheet':('Open sheet','tap','presence','Choose a destination','present'),
 'motion-bouncy-accordion':('What is Span?','tap','presence','A native, reusable component library.','present'),
 'motion-button':('Primary','tap','prefix','Clicks:','Clicks: 1'),
 'motion-card':('Press to select this surface.','tap','prefix','Card:','Card: Selected'),
 'motion-checkbox':('Accept terms','tap','checked','Accept terms','Checked'),
 'motion-citations':('Sources · 2','two-taps','citation-selected','Compose','selected','Compose'),
 'motion-code-block':('Wrap','tap','presence','Unwrap','present'),
 'motion-color-picker':('slider','slider','visual','','visible'),
 'motion-confetti':('Celebrate','tap','transient','','visible'),
 'motion-copy-button':('Copy','tap','prefix','Copies:','Copies: 1'),
 'motion-donut':('slider','slider','numeric','%','high'),
 'motion-expandable-control':('Share','tap','presence','Done','present'),
 'motion-file-diff':('Main.kt','tap','presence','new()','absent'),
 'motion-follow-button':('Follow','follow','prefix','Subscription:','Subscription: Following'),
 'motion-image-generation':('Toggle result','tap','presence','complete','present'),
 'motion-image-viewer':('View images','two-taps','presence','2/2','present','Next'),
 'motion-input':('EditText','type','edit','','Maya','Maya'),
 'motion-keypad':('7','tap','presence','Enter PIN','absent'),
 'motion-like-button':('Like','tap','prefix','Likes:','Likes: 129'),
 'motion-line-chart':('Point: 0','chart','prefix','Point:','Point: 4'),
 'motion-loader':('','present','title','','visible'),
 'motion-loading-states':('','present','title','','visible'),
 'motion-lock-toggle':('Lock','tap','prefix','Lock:','Lock: Unlocked'),
 'motion-menu':('Actions','two-taps','presence','flutter','present','Flutter'),
 'motion-message':('','present','title','','visible'),
 'motion-message-bubble':('','present','title','','visible'),
 'motion-message-scroller':('Add message','tap','presence','Message 4','present'),
 'motion-morphing-modal':('Open details','tap','presence','Modal content','present'),
 'motion-multi-select':('Choose options','three-taps','presence','Choose options','absent','Flutter','Done'),
 'motion-mute-toggle':('Mute','tap','prefix','Audio:','Audio: Muted'),
 'motion-notification-bell':('New notification','tap','prefix','Unread:','Unread: 1'),
 'motion-number':('Increase','tap','presence','127','present'),
 'motion-otp-input':('EditText','type','otp','','123456','123456'),
 'motion-prompt-input':('EditText','type-send','prompt-sent','Hello','sent','Hello','Send'),
 'motion-radio':('flutter','tap','selected','flutter','Selected'),
 'motion-range-slider':('slider','slider','numeric','','high'),
 'motion-select':('Expo','two-taps','presence','Flutter','present','Flutter'),
 'motion-slide-button':('Slide to confirm','slide','presence','Confirmed','present'),
 'motion-sortable-stack':('gesture-sort-showcase','sort','prefix','Order:','Order: Build component,Verify behavior,Inspect data flow'),
 'motion-sparkline':('','present','title','','visible'),
 'motion-star-rating':('Rating','slider','presence','★','present'),
 'motion-streaming-response':('Finish','tap','presence','Thinking…','absent'),
 'motion-swipe-deck':('gesture-deck-showcase','deck','prefix','Deck:','Deck: Liked Maya'),
 'motion-swipeable-list':('gesture-list-showcase','list-delete','prefix','Action:','Action: Delete Inspect data flow'),
 'motion-switch':('Notifications','tap','checked','Notifications','Checked'),
 'motion-tabs':('flutter','tap','prefix','Panel:','Panel: flutter'),
 'motion-text-animation':('Change text','tap','presence','Ready','present'),
 'motion-toast':('Show toast','tap','presence','Saved 4','present'),
 'motion-todo-list':('Complete build','tap','presence','Tasks · 2 of 3','present'),
 'motion-tool-approval':('Hold to allow','hold-long','presence','running','present'),
 'motion-tool-result':('Complete','tap','presence','complete','present'),
 'motion-upvote-button':('Upvote','tap','prefix','Votes:','Votes: 413'),
 'motion-voice-orb':('Listening','tap','visual','','visible'),
 'motion-wheel-picker':('25','tap','presence','2026-12-25','present'),
}
CORE=[k for k in S if not k.startswith('motion-')]
MOTION=[k for k in S if k.startswith('motion-')]

def strings(data):
    return [n.field(x,k).strip() for x in n.nodes(data) for k in ('text','content-desc','state-desc') if n.field(x,k).strip()]
def contains(data,label):
    return any(label in v for v in strings(data))
def match_exact(data,label):
    return any(label==v for v in strings(data))
def prefix(data,label):
    return next((v for v in strings(data) if v.startswith(label)),'not present')
def title(cid):return ' '.join(w.capitalize() if w!='otp' else 'OTP' for w in cid.removeprefix('motion-').split('-'))
def observed(data,cid):
    target,kind,mode,label,expected,*extra=S[cid]
    if mode in ('title','visual','transient'):
        # The actual route title is observed; no synthetic state label is asserted.
        if not match_exact(data,title(cid)):raise RuntimeError('Actual title missing '+title(cid))
        return 'visible'
    if mode=='presence':return 'present' if contains(data,label) else 'absent'
    if mode=='prefix':return prefix(data,label)
    if mode=='checked' or mode=='selected':
        b=n.find(data,label)
        candidates=[x for x in n.nodes(data) if n.bounds(x)==b and (n.field(x,'checkable')=='true' or n.field(x,'selected')=='true' or n.field(x,'checked')=='true')]
        if not candidates:
            # Compose may expose inner text and ancestor with identical label.
            candidates=[x for x in n.nodes(data) if n.bounds(x)==b]
        checked=any(n.field(x,'checked')=='true' or n.field(x,'selected')=='true' for x in candidates)
        return ('Selected' if checked else 'Unselected') if mode=='selected' else ('Checked' if checked else 'Unchecked')
    if mode=='citation-selected':return 'selected' if sum(v==label for v in strings(data))>=2 else 'not selected'
    if mode=='prompt-sent':
        edit=next((x for x in n.nodes(data) if n.field(x,'class').endswith('EditText')),None)
        return 'sent' if match_exact(data,label) and edit is not None and n.field(edit,'text') in ('','Ask anything…') else 'not sent'
    if mode=='edit':
        x=next((x for x in n.nodes(data) if n.field(x,'class').endswith('EditText')),None)
        if x is None:return 'not present'
        return n.field(x,'text')
    if mode=='otp':
        if any(expected in v for v in strings(data)) or all(match_exact(data,c) for c in expected):return expected
        return 'not complete'
    if mode=='numeric':
        values=[int(re.fullmatch(r'(\d+)'+re.escape(label),v).group(1)) for v in strings(data) if re.fullmatch(r'(\d+)'+re.escape(label),v)]
        return 'high' if any(v>=65 for v in values) else 'low'
    if mode=='scroll':
        return 'later' if not contains(data,'Row 0') and any(contains(data,'Row '+str(i)) for i in range(5,15)) else 'initial'
    raise RuntimeError(mode)

def tap(b):n.touch(b)
def stepwise(x,y,x2,y2,steps=12,dwell=.15,hold=.12):
    commands=[f'input motionevent DOWN {x} {y}',f'sleep {hold}']
    for i in range(1,steps+1):
        commands.extend([f'input motionevent MOVE {round(x+(x2-x)*i/steps)} {round(y+(y2-y)*i/steps)}','sleep 0.04'])
    commands.extend([f'sleep {dwell}',f'input motionevent UP {x2} {y2}'])
    n.shell('; '.join(commands),timeout=18)
def scroll_bounds(data):
    b=[n.bounds(x) for x in n.nodes(data) if n.field(x,'scrollable')=='true' and n.bounds(x)]
    if not b:raise RuntimeError('No actual native scrollable container')
    return min(b,key=lambda z:(z[2]-z[0])*(z[3]-z[1]))
def await_state(cid,expected):
    return n.await_feedback(cid,expected,reader=observed,validator=lambda a,b:a==b)[0]

def prepare(cid,data):
    label,kind,mode,state_label,expected,*extra=S[cid]
    if kind=='present':return data,None,None,lambda:None,expected,cid,'presentation-only'
    b=n.find(data,label,actionable=kind not in ('slider','slide','chart','sort','deck','list-delete')) if kind!='scroll' else scroll_bounds(data)
    second=None;third=None;density=float(re.findall(r'density:\s*(\d+)',n.shell('wm','density'))[-1])/160
    if kind in ('two-taps','three-taps','reopen','type-send','toast-three'):
        if kind=='type-send':
            n.enter(b,extra[0]);time.sleep(.5);second=n.find(n.xml(),extra[1])
        elif kind=='toast-three':
            tap(b);second=n.find(await_state(cid,'Toasts: 1'),label);tap(second);third=n.find(await_state(cid,'Toasts: 2'),label);tap(third);await_state(cid,'Toasts: 3')
        else:
            tap(b);time.sleep(.7);second=n.find(n.xml(),extra[0])
            if kind in ('three-taps','reopen'):
                tap(second);time.sleep(.6);third=n.find(n.xml(),extra[1] if kind=='three-taps' else label)
        data=n.launch(cid);b=n.find(data,label)
    elif mode=='transient':
        # Source actual Confetti Canvas is 120dp high immediately below the
        # actual Celebrate button, with 12dp gallery spacing. Measure its center ROI.
        cy=b[3]+round(12*density);half=round(115*density);cx=n.SIZE[0]//2
        n.TRANSIENT_ROI=[cx-half,cy,cx+half,min(n.SIZE[1],cy+round(120*density))]
        n.GEOMETRY_BASIS='actual Celebrate button bounds + pinned source 120dp confetti canvas and 12dp gallery spacing'
    elif kind=='chart':
        # The actual footer bounds identify the immediately preceding 160dp Canvas,
        # with the exact 12dp gallery item spacing. The preview content is centered.
        footer=n.find(data,label,False);left=footer[0];right=n.SIZE[0]-left;bottom=footer[1]-round(12*density)
        b=[left,bottom-round(160*density),right,bottom];n.GEOMETRY_BASIS='actual Point footer bounds + exact source 160dp chart height and 12dp catalog spacing'
    elif kind=='sort':
        first=n.find(data,'Inspect data flow',False);last=n.find(data,'Verify behavior',False)
        b=first;second=last
    elif kind=='list-delete':
        b=n.find(data,'Inspect data flow',False)
    def action():
        if kind in ('tap','follow'):tap(b)
        elif kind=='hold-long':
            x,y=n.pt(b);n.shell('input','swipe',x,y,x,y,800)
        elif kind=='type':
            n.enter(b,extra[0]);time.sleep(.5);n.shell('input','keyevent',4)
        elif kind=='type-send':
            n.enter(b,extra[0]);time.sleep(.8);tap(second);time.sleep(.3);n.shell('input','keyevent',4)
        elif kind in ('two-taps','three-taps','reopen','toast-three'):
            tap(b);time.sleep(.9);tap(second)
            if kind!='two-taps':time.sleep(.9);tap(third)
        elif kind=='slider':n.sweep(b,.35,.82,500)
        elif kind=='slide':n.sweep(b,.07,.98,650)
        elif kind=='scroll':
            x,y=n.pt(b,.55,.82);x2,y2=n.pt(b,.55,.15);n.shell('input','swipe',x,y,x2,y2,600)
        elif kind=='chart':
            x,y=n.pt(b,.8,.5);n.shell('input','tap',x,y)
        elif kind=='deck':
            x,y=n.pt(b,.20,.30);x2,y2=n.pt(b,.88,.30);stepwise(x,y,x2,y2)
        elif kind=='list-delete':
            x,y=n.pt(b,.90,.5);x2,y2=n.pt(b,.07,.5);stepwise(x,y,x2,y2)
        elif kind=='sort':
            x=b[0]+round(26*density);y=n.pt(b)[1];y2=n.pt(second)[1]+round(15*density)
            stepwise(x,y,x,y2,steps=8,dwell=.15,hold=.45)
        else:raise RuntimeError(kind)
    return data,b,second,action,expected,cid,('toggle-sequence' if kind in ('reopen','toast-three','type-send') else 'long-drag' if kind in ('deck','list-delete','sort') else kind)
def kwargs(cid):
    mode=S[cid][2]
    return dict(prepare_action=prepare,reader=observed,validator=lambda a,b:a==b,
                presentation=mode=='title',visual_only=mode=='visual',transient=mode=='transient',autonomous=cid in ('motion-loader','motion-loading-states','spinner','skeleton','skeleton-group'))
