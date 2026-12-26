"use client";

import {useEffect,useRef,useState,type ReactNode} from "react";
import {DemoFrame} from "./demo-frame";
import {nativeFrameworkLabels,parseNativeManifest,type NativeFramework,type NativeManifest,type NativeVideoEntry} from "../native-video-manifest";

type RecordingState =
  | {status:"loading"}
  | {status:"unavailable";reason:string}
  | {status:"available";entry:NativeVideoEntry};

export function useNativeRecording(componentId:string, framework:NativeFramework, componentIds:Set<string>):RecordingState {
  const [manifest,setManifest]=useState<NativeManifest|null>(null);
  const [failed,setFailed]=useState(false);
  useEffect(()=>{
    const controller=new AbortController();
    fetch("./native-videos/manifest.json",{cache:"no-store",signal:controller.signal})
      .then(response=>{if(!response.ok)throw Error("Native recording catalog unavailable");return response.json();})
      .then(value=>setManifest(parseNativeManifest(value,componentIds)))
      .catch(error=>{if(error?.name!=="AbortError")setFailed(true);});
    return ()=>controller.abort();
  },[componentIds]);
  if(failed)return {status:"unavailable",reason:"Native recording metadata is unavailable. The interactive web example is shown instead."};
  if(!manifest)return {status:"loading"};
  const entry=manifest.videos.find(item=>item.componentId===componentId&&item.framework===framework);
  if(!entry)return {status:"unavailable",reason:"No verified "+nativeFrameworkLabels[framework]+" recording is available for this component yet. The interactive React web example is shown instead, not native footage."};
  return {status:"available",entry};
}

function formatDuration(milliseconds:number){
  const total=Math.round(milliseconds/1000);
  return total<60?total+"s":Math.floor(total/60)+":"+String(total%60).padStart(2,"0");
}

function NativeRecording({entry,title,onFailure}:{entry:NativeVideoEntry;title:string;onFailure:()=>void}){
  const stage=useRef<HTMLDivElement>(null);
  const video=useRef<HTMLVideoElement>(null);
  const programmaticPause=useRef(false);
  const [hasEntered,setHasEntered]=useState(false);
  const [visible,setVisible]=useState(false);
  const [prefKnown,setPrefKnown]=useState(false);
  const [reduced,setReduced]=useState(true);
  const [manualPaused,setManualPaused]=useState(false);
  const [focused,setFocused]=useState(false);
  const [playing,setPlaying]=useState(false);
  const [playDenied,setPlayDenied]=useState(false);
  const [preferWebM,setPreferWebM]=useState(false);
  const [formatKnown,setFormatKnown]=useState(false);
  useEffect(()=>{const supportsVP9=Boolean(video.current?.canPlayType('video/webm; codecs="vp9"'));const supportsMP4=Boolean(video.current?.canPlayType('video/mp4; codecs="avc1.42E01E"'));setPreferWebM(Boolean(entry.webm&&supportsVP9&&(entry.webm.purpose==="smaller"||!supportsMP4)));setFormatKnown(true);},[entry.webm]);
  useEffect(()=>{
    const query=window.matchMedia("(prefers-reduced-motion: reduce)");
    const update=()=>{setReduced(query.matches);setPrefKnown(true);};
    update();
    query.addEventListener("change",update);
    return ()=>query.removeEventListener("change",update);
  },[]);
  useEffect(()=>{
    const element=stage.current;
    if(!element)return;
    if(!("IntersectionObserver" in window)){setHasEntered(true);setVisible(true);return;}
    const observer=new IntersectionObserver(([record])=>{
      const inView=record.isIntersecting&&record.intersectionRatio>=.2;
      setVisible(inView);
      if(inView)setHasEntered(true);
    },{threshold:[0,.2]});
    observer.observe(element);
    return ()=>observer.disconnect();
  },[]);
  useEffect(()=>{
    const media=video.current;
    if(!media||!hasEntered||!prefKnown||!formatKnown)return;
    if(visible&&!reduced&&!manualPaused){
      void media.play().catch(()=>setPlayDenied(true));
    }else if(!visible&&!media.paused){
      programmaticPause.current=true;
      media.pause();
    }
  },[hasEntered,prefKnown,visible,reduced,manualPaused,preferWebM,formatKnown]);
  // Stop an existing automatic loop when the OS reduced-motion preference changes.
  useEffect(()=>{
    if(reduced&&video.current&&!video.current.paused){
      programmaticPause.current=true;
      video.current.pause();
    }
  },[reduced]);
  const suppliedBezel=entry.device.platform==="ios";
  const playerLabel=nativeFrameworkLabels[entry.framework]+" native recording of "+title;
  function toggle(){
    const media=video.current;
    if(!media)return;
    if(!media.paused){
      setManualPaused(true);
      media.pause();
    }else{
      setHasEntered(true);
      setManualPaused(false);
      if(media.src)void media.play().catch(()=>setPlayDenied(true));
    }
  }
  return <div className="native-recording">
    {/* Actual Apache-2.0 HeroUI DemoFrame is around the video stage. The iOS showcase bezel was supplied by the Span owner; the native screen bytes are unmodified. */}
    <DemoFrame className="w-full" size="md" stageClassName="native-landscape-shell">
    <div ref={stage} className="native-landscape-stage" data-device-platform={entry.device.platform} data-focus={focused?"true":"false"}>
      <div className="native-phone-frame" data-supplied-bezel={suppliedBezel?"true":undefined} style={{aspectRatio:suppliedBezel?"1350/2760":entry.width+"/"+entry.height}}>
      <div className="native-device-screen">
      <video
        ref={video}
        aria-label={playerLabel}
        aria-describedby="native-recording-interaction"
        src={hasEntered&&formatKnown?"./native-videos/"+(preferWebM&&entry.webm?entry.webm.file:entry.file):undefined}
        preload={hasEntered?"metadata":"none"}
        poster={hasEntered&&entry.thumbnail?"./native-videos/"+entry.thumbnail.poster.file:undefined}
        muted
        playsInline
        loop={prefKnown&&!reduced}
        autoPlay={hasEntered&&visible&&prefKnown&&!reduced&&!manualPaused}
        controls
        onError={()=>{if(preferWebM){setPreferWebM(false);return;}onFailure();}}
        onPlay={()=>{setPlaying(true);setPlayDenied(false);setManualPaused(false);}}
        onPause={()=>{setPlaying(false);if(programmaticPause.current){programmaticPause.current=false;}else if(visible){setManualPaused(true);}}}
        onEnded={()=>{setPlaying(false);if(reduced)setManualPaused(true);}}
      />
      </div>
      {suppliedBezel&&<img className="native-device-bezel" src="./frames/user-iphone-bezel.png" alt="" aria-hidden="true" decoding="async"/>}
      {!hasEntered&&<div className="native-video-wait" role="status">Recording loads when visible</div>}
      </div>
    </div>
    </DemoFrame>
    <div className="native-video-control-row">
      <button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" onClick={toggle} disabled={!hasEntered}>{playing?"Pause recording":"Play recording"}</button>
      <button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" aria-pressed={focused} aria-label="Focus component" onClick={()=>setFocused(v=>!v)}>{focused?"Show full device":"Focus component"}</button>
      <span className="span-setup">{formatDuration(entry.durationMs)} · Muted · {preferWebM?"WebM VP9":"MP4"}</span>
    </div>
    {focused&&<p className="span-setup text-center">Magnified center of the actual recording. The top and bottom of the device may be cropped.</p>}
    {playDenied&&<p className="span-setup text-center" role="status">Autoplay is unavailable. Press Play recording.</p>}
    <div className="native-video-evidence">
      <b>{nativeFrameworkLabels[entry.framework]} · Native screen recording</b>{suppliedBezel&&<p className="span-setup">User-supplied iPhone showcase bezel; capture pixels unchanged.</p>}
      <p className="span-setup">{entry.device.name} · {entry.device.platform==="ios"?"iOS":"Android"} {entry.device.osVersion} · {entry.device.simulator?(entry.device.platform==="android"?"Emulator":"Simulator"):"Physical device"}{entry.theme?" · "+entry.theme+" theme":""}</p>
      <p id="native-recording-interaction" className="span-setup"><b>Observed interaction:</b> {entry.interaction}</p>
      <div className="flex flex-wrap gap-3 text-sm">
        <a className="span-source" href={"https://github.com/rsmp15/span/commit/"+entry.sourceCommit}>Recording revision {entry.sourceCommit.slice(0,8)} ↗</a>
        {entry.implementationCommit&&<a className="span-source" href={"https://github.com/rsmp15/span/commit/"+entry.implementationCommit}>Verified implementation {entry.implementationCommit.slice(0,8)} ↗</a>}
        <a className="span-source" href={entry.sourceRun}>Capture run ↗</a>
      </div>
      {entry.captureNote&&<p className="span-setup">{entry.captureNote}</p>}
      <details className="span-setup mt-2"><summary>Recording checksum and dimensions</summary><code className="native-video-checksum">{entry.sha256}</code><p>{entry.width} × {entry.height} · {(entry.bytes/1024/1024).toFixed(2)} MiB</p></details>
    </div>
  </div>;
}

export function NativeVideoPreview({recording,title,fallback}:{recording:RecordingState;title:string;fallback:ReactNode}){
  const [failed,setFailed]=useState(false);
  if(recording.status!=="available"||failed){
    const reason=failed?"This native recording could not be played. The interactive React web example is shown instead.":recording.status==="unavailable"?recording.reason:"Checking for a verified native recording. The interactive web reference is shown below.";
    return <><div className="native-video-notice" role="status" data-native-video-unavailable={recording.status==="unavailable"||failed?"true":undefined}>{reason}</div>{fallback}</>;
  }
  return <NativeRecording entry={recording.entry} title={title} onFailure={()=>setFailed(true)}/>;
}
