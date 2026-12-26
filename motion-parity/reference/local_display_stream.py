"""Native emulator display stream using authenticated local SDK gRPC.

A new screenshot is supplied by the emulator when it produces a new frame.
Use SDK-shipped proto, preserve original sequence/timestamp and exact pixel
hash, no inserted frames. JWT only permits the two screenshot RPCs and is
never printed or uploaded. No insecure gRPC port is opened.
"""
import base64,json,os,pathlib,time,uuid,threading
import grpc,jwt
from cryptography.hazmat.primitives.asymmetric import ec
import emulator_controller_pb2 as pb
import emulator_controller_pb2_grpc as pbgrpc

P=pathlib.Path
SERVICE='/android.emulation.control.EmulatorController/'
METHODS=[SERVICE+'streamScreenshot',SERVICE+'getScreenshot']

def discover(serial):
    serial=serial.removeprefix('emulator-')
    roots={P(v) for v in (os.getenv('XDG_RUNTIME_DIR'),os.getenv('TMPDIR')) if v}
    roots.update((P('/tmp'),P('/run/user')/str(os.getuid()),P.home()/'.cache',P.home()/'.android'))
    for root in roots:
        for file in (root/'avd'/'running').glob('pid_*.ini'):
            values={}
            for line in file.read_text(errors='replace').splitlines():
                if '=' in line:
                    key,value=line.split('=',1);values[key.strip()]=value.strip()
            if values.get('port.serial')==serial and values.get('grpc.port'):
                return values
    raise RuntimeError('Local emulator gRPC discovery record not available')

def b64(n):return base64.urlsafe_b64encode(n.to_bytes(32,'big')).decode().rstrip('=')

class LocalDisplay:
    def __init__(self,serial,width=540,height=1200):
        self.values=discover(serial);self.width=width;self.height=height
        self.channel=None;self.keypath=None
    def __enter__(self):
        keydir=P(self.values.get('grpc.jwks',''))
        if not keydir.is_absolute() or not keydir.is_dir() or keydir.stat().st_uid!=os.getuid():
            raise RuntimeError('Local secure emulator JWT discovery key directory unavailable')
        private=ec.generate_private_key(ec.SECP256R1())
        numbers=private.public_key().public_numbers();kid=str(uuid.uuid4())
        public={'kty':'EC','crv':'P-256','x':b64(numbers.x),'y':b64(numbers.y),'kid':kid,'use':'sig','alg':'ES256'}
        self.keypath=keydir/(kid+'.jwk')
        fd=os.open(self.keypath,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
        with os.fdopen(fd,'w') as f:json.dump({'keys':[public]},f)
        try:
            active=P(self.values.get('grpc.jwk_active',''))
            if active.is_absolute():
                deadline=time.monotonic()+5
                while time.monotonic()<deadline:
                    try:
                        if kid in active.read_text():break
                    except OSError:pass
                    time.sleep(.1)
            now=int(time.time());token=jwt.encode({'aud':METHODS,'iat':now-2,'exp':now+300},private,algorithm='ES256',headers={'kid':kid})
            self.metadata=(('authorization','Bearer '+token),)
            self.channel=grpc.insecure_channel('127.0.0.1:'+str(int(self.values['grpc.port'])),options=[('grpc.max_receive_message_length',32*1024*1024)])
            grpc.channel_ready_future(self.channel).result(timeout=8)
            self.stub=pbgrpc.EmulatorControllerStub(self.channel)
            self.request=pb.ImageFormat(format=pb.ImageFormat.RGB888,width=self.width,height=self.height,display=0)
            return self
        except Exception:
            self.__exit__(None,None,None);raise
    def __exit__(self,*_):
        if self.channel:self.channel.close()
        if self.keypath:self.keypath.unlink(missing_ok=True)
    def baseline(self):
        return self.record(self.stub.getScreenshot(self.request,metadata=self.metadata,timeout=8))
    def record(self,image):
        w,h=int(image.format.width or image.width),int(image.format.height or image.height)
        if not w or not h or not image.image:return None
        raw=bytes(image.image)
        if len(raw)!=w*h*3:raise RuntimeError('Unexpected RGB888 screenshot length')
        return {'width':w,'height':h,'sequence':int(image.seq),'timestampUs':int(image.timestampUs),
                'hostArrivalMonotonicNs':time.monotonic_ns(),'raw':raw}
    def capture(self,gesture):
        rows=[];errors=[];connected=threading.Event()
        call=self.stub.streamScreenshot(self.request,metadata=self.metadata,timeout=12)
        def receive():
            try:
                for image in call:
                    frame=self.record(image)
                    if frame is not None:
                        rows.append(frame);connected.set()
                        if len(rows)>=300:break
            except grpc.RpcError as e:
                if e.code() not in (grpc.StatusCode.CANCELLED,grpc.StatusCode.DEADLINE_EXCEEDED):
                    errors.append(e.code().name)
            except Exception as e:errors.append(type(e).__name__)
            finally:connected.set()
        worker=threading.Thread(target=receive,daemon=True);worker.start()
        try:
            connected.wait(timeout=3)
            if errors:raise RuntimeError('Native display stream unavailable: '+','.join(errors))
            time.sleep(.8)
            begin=time.monotonic_ns();gesture();end=time.monotonic_ns()
            time.sleep(1.2)
        finally:
            call.cancel();worker.join(timeout=3)
        if errors:raise RuntimeError('Native display stream error: '+','.join(errors))
        if len(rows)<4:raise RuntimeError(f'Only {len(rows)} actual streamed display frames')
        return rows,begin,end
