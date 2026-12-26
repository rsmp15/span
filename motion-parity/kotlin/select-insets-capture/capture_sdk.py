"""Native Android fixture v2: record real controls and verify displayed states."""
import base64,hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
P=pathlib.Path;ROOT=P(os.getenv('SPAN_REFERENCE_OUT','motion-parity/evidence-v2'));ROOT.mkdir(parents=True,exist_ok=True)

def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def sdk_call(action,x=None,y=None,duration=None):
    args=['shell','am','instrument','-w','-r','-e','action',action]
    if x is not None:args+=['-e','x',str(x),'-e','y',str(y),'-e','duration',str(duration)]
    output=subprocess.check_output(['adb',*args,'dev.span.nativecapture/.CaptureInstrumentation'],text=True,timeout=25).strip()
    result={}
    for line in output.splitlines():
        prefix='INSTRUMENTATION_RESULT: '
        if line.startswith(prefix):
            key,sep,value=line[len(prefix):].partition('=')
            if sep and key.startswith('span_'):result[key]=value
    if 'span_capture_error' in result:raise RuntimeError('Actual SDK instrumentation: '+result['span_capture_error'])
    if 'INSTRUMENTATION_CODE: -1' not in output:raise RuntimeError('Actual fixture instrumentation failed: '+output[-1400:])
    return result
def snapshot():
    if os.environ.get('SPAN_NATIVE_SDK_DUMP')=='1':
        result=sdk_call('dump')
        if 'span_xml_base64' not in result:raise RuntimeError('No actual SDK XML returned')
        return base64.b64decode(result['span_xml_base64']).decode('utf-8')
    adb('shell','uiautomator','dump','/sdcard/span-motion-v2.xml')
    return adb('shell','cat','/sdcard/span-motion-v2.xml')
def get_nodes(xml):return [n for n in ET.fromstring(xml).iter('node') if n.get('visible-to-user','true')=='true']
def find_node(xml,label):
    nodes=get_nodes(xml)
    exact=next((n for n in nodes if label in (n.get('text'),n.get('content-desc'))),None)
    if exact is not None:return exact
    # Actual Android RN accessibility appends localized value to Switch and
    # Slider target descriptions (e.g. "motion slider thumb, 25"). State
    # assertions remain exact and are never accepted by prefix matching.
    if label in ('motion switch','motion slider thumb','motion option one','motion option two'):
        matches=[n for n in nodes if (n.get('content-desc') or '').startswith(label+',')]
        if len(matches)==1:return matches[0]
    return None
def bounds(xml,label):
    n=find_node(xml,label)
    if n is None:raise RuntimeError('Missing actual control: '+label)
    b=[int(v) for v in re.findall(r'\d+',n.get('bounds',''))]
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError(f'Invalid bounds {label}: {b}')
    return b
def match_state(xml,expected):
    # normal alternatives allow a slider endpoint ±1 due density rounding.
    for label in expected:
        if find_node(xml,label) is not None:return label
    return None
def wait_state(expected,timeout=20):
    end=time.monotonic()+timeout
    xml=''
    while time.monotonic()<end:
        try:
            xml=snapshot();actual=match_state(xml,expected)
            if actual:return xml,actual
        except (ET.ParseError,subprocess.CalledProcessError,subprocess.TimeoutExpired,RuntimeError) as error:print(type(error).__name__,str(error)[:250],flush=True)
        time.sleep(.4)
    (ROOT/'failure-state.xml').write_text(xml)
    screen(ROOT/'failure-screen.png')
    try:
        labels=[(n.get('text'),n.get('content-desc')) for n in get_nodes(xml) if n.get('text') or n.get('content-desc')]
        print('Actual fixture labels at failed endpoint:',labels,flush=True)
    except ET.ParseError:pass
    raise RuntimeError('Native state not observed: '+str(expected))
def screen(path):
    path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def center(b):return ((b[0]+b[2])//2,(b[1]+b[3])//2)
def support_bounds(xml):
    labels=['motion button','motion switch','motion slider track','motion slider thumb','motion tab short','motion tab long','motion select','motion option one','motion option two','motion beui checkbox','Motion accordion probe','Motion follower','Add to cart','Add one','Remove one','Remove from cart']
    result={}
    for label in labels:
        if find_node(xml,label) is not None:
            try:result[label]=bounds(xml,label)
            except RuntimeError:pass
    return result

