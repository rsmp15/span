"use client";

import {useEffect,useRef,useState,useMemo,type ReactNode} from "react";
import {DemoFrame} from "./demo-frame";
import {NativeDeviceFrame} from "./native-device-frame";
import presentationEvents from "../native-presentation-events.json";
import {nativeFrameworkLabels,parseNativeManifest,selectNativeVideo,getRecordedThemes,type NativeThemeChoice,type NativeFramework,type NativeManifest,type NativeVideoEntry} from "../native-video-manifest";

type RecordingState =
  | {status:"loading"}
  | {status:"unavailable";reason:string;themeStatus?:ReturnType<typeof getRecordedThemes>}
  | {status:"available";entry:NativeVideoEntry;themeStatus:ReturnType<typeof getRecordedThemes>};

export function useNativeRecording(componentId:string, framework:NativeFramework, componentIds:Set<string>,theme:NativeThemeChoice="available"):RecordingState {
  const [manifest,setManifest]=useState<NativeManifest|null>(null);
  const [failed,setFailed]=useState(false);
  useEffect(()=>{
    const controller=new AbortController();
    setManifest(null);setFailed(false);
    fetch("./native-videos/components/"+componentId+".json",{cache:"no-cache",signal:controller.signal})
      .then(response=>{if(!response.ok)throw Error("Native recording catalog unavailable");return response.json();})
      .then(value=>setManifest(parseNativeManifest(value,componentIds)))
      .catch(error=>{if(error?.name!=="AbortError")setFailed(true);});
    return ()=>controller.abort();
  },[componentId,componentIds]);
  if(failed)return {status:"unavailable",reason:"Native recording metadata is unavailable."};
  if(!manifest)return {status:"loading"};
  const entry=selectNativeVideo(manifest,componentId,framework,theme),themeStatus=getRecordedThemes(manifest,componentId,framework);
  if(!entry)return {status:"unavailable",reason:theme==="available"?"No verified "+nativeFrameworkLabels[framework]+" recording is available for this component yet.":"No verified "+(theme==="legacy"?"legacy":theme==="light"?"Light":"Dark")+" native recording is available for this component and framework yet. The other theme is not substituted.",themeStatus};
  return {status:"available",entry,themeStatus};
}

function readableCaptureState(state:string){
  const matches=state.match(/\{[^{}]*\}/g);
  if(!matches?.length)return state;
  try{return matches.map(s=>{const x=JSON.parse(s) as {label?:string;checked?:string;selected?:string;absent?:boolean};const label=x.label??"";const suffix=x.absent?" (not visible)":x.checked==="true"?" (checked)":x.checked==="false"?" (unchecked)":x.selected==="true"?" (selected)":x.selected==="false"?" (not selected)":"";return label+suffix;}).filter(Boolean).join("; ")||state;}catch{return state;}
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
  // The focus control sits below the preview. On narrow screens the browser may
  // scroll the focused button into view, leaving the top of the phone behind the
  // sticky page header. Recenter the actual stage only when the complete hardware
  // frame would otherwise be obstructed. Native pixels and bezel geometry stay fixed.
  useEffect(()=>{
    if(!focused||!stage.current)return;
    const el=stage.current;
    const frame=el.querySelector(".native-phone-frame");
    if(!frame)return;
    const viewport=window.visualViewport;
    const top=viewport?.offsetTop??0,bottom=top+(viewport?.height??window.innerHeight);
    const header=document.querySelector("#nd-subnav")?.getBoundingClientRect();
    const clearTop=Math.max(top,header?.bottom??top)+12;
    const rect=frame.getBoundingClientRect();
    if(rect.top<clearTop||rect.bottom>bottom-12){
      const raf=requestAnimationFrame(()=>el.scrollIntoView({block:"center",inline:"nearest",behavior:reduced?"instant":"smooth"}));
      return ()=>cancelAnimationFrame(raf);
    }
  },[focused,reduced]);

  const [framed,setFramed]=useState(true);

  const [framed,setFramed]=useState(true);
  const [playing,setPlaying]=useState(false);
  const [playDenied,setPlayDenied]=useState(false);
  const [preferWebM,setPreferWebM]=useState(false);
  const [formatKnown,setFormatKnown]=useState(false);
  const [presentation,setPresentation]=useState(true);
  const [browserControls,setBrowserControls]=useState(false);
  const [mediaReady,setMediaReady]=useState(false);
  const [position,setPosition]=useState(0);
  const [seekEnd,setSeekEnd]=useState(0);
  const [mediaDuration,setMediaDuration]=useState<number|null>(null);
  const expectedDuration=(preferWebM&&entry.webm?entry.webm.durationMs:entry.durationMs)/1000;
  const durationSeconds=mediaDuration??expectedDuration;
  function updateMediaTime(){
    const media=video.current;if(!media)return;
    if(Number.isFinite(media.currentTime))setPosition(media.currentTime);
    const actual=Number.isFinite(media.duration)&&media.duration>0?media.duration:null;
    setMediaDuration(actual);
    const end=media.seekable.length?media.seekable.end(media.seekable.length-1):0;
    setSeekEnd(Number.isFinite(end)?Math.min(end,actual??expectedDuration):0);
  }
  function seek(value:number){
    const media=video.current;if(!media||!media.seekable.length)return;
    // Only expose a decoded native media seek range; never simulate a clock/frame.
    const target=Math.min(Math.max(0,value),seekEnd);
    for(let i=0;i<media.seekable.length;i++)if(target>=media.seekable.start(i)&&target<=media.seekable.end(i)){
      media.currentTime=target;updateMediaTime();return;
    }
  }
  const timeLabel=(seconds:number,precise=false)=>Math.floor(seconds/60)+":"+String(Math.floor(seconds%60)).padStart(2,"0")+(precise?"."+String(Math.floor((seconds%1)*10)):"");
  type GuidedEvent={framework:string;componentId:string;sourceSha256:string;responseMs:number;x:number;y:number;basis:string;nativeMarker?:boolean};
  const legacyAnnotation=(presentationEvents as GuidedEvent[]).find(event=>event.componentId===entry.componentId&&event.framework===entry.framework&&event.sourceSha256===entry.sha256&&event.basis==="observed-response"&&event.responseMs>0&&event.responseMs<entry.durationMs);
  const nativeAnchors=entry.themeRecapture?.actualInputAnchors;
  const nativeAnnotations=useMemo(()=>nativeAnchors?.map(a=>({framework:entry.framework,componentId:entry.componentId,sourceSha256:entry.sha256,responseMs:a.atSeconds*1000,x:a.devicePointPx[0]/a.deviceSizePx[0],y:a.devicePointPx[1]/a.deviceSizePx[1],basis:"native-clock-receipt"} as GuidedEvent))??[],[nativeAnchors,entry.framework,entry.componentId,entry.sha256]);
  const annotation=nativeAnnotations[0]??legacyAnnotation;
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
  const effectActive=Boolean(annotation&&presentation&&!reduced&&!focused&&visible);
  useEffect(()=>{
    const node=stage.current,media=video.current;
    if(!node||!media||!annotation||!effectActive)return;
    let frame=0;
    const clamp=(v:number)=>Math.min(1,Math.max(0,v));
    const ease=(v:number)=>{v=clamp(v);return v*v*(3-2*v);};
    const paint=()=>{
      const t=media.currentTime*1000, active=nativeAnnotations.find(a=>t>=a.responseMs-780&&t<=a.responseMs+700)??annotation,event=active.responseMs,start=Math.max(0,event-780);
      const progress=ease((t-start)/Math.max(1,event-start));
      const arrival=ease((t-start)/220), fade=1-ease((t-event-160)/300);
      const x=.5+(active.x-.5)*progress,y=.96+(active.y-.96)*progress;
      const scale=1+0.58*ease((t-start)/440)*(1-ease((t-event-700)/600));
      node.style.setProperty("--native-presentation-x",x*100+"%");node.style.setProperty("--native-presentation-y",y*100+"%");
      node.style.setProperty("--native-presentation-opacity",String(t<start?0:arrival*fade));
      node.style.setProperty("--native-presentation-scale",String(scale));
      node.style.setProperty("--native-presentation-pointer-inverse-scale",String(1/scale));
      node.style.setProperty("--native-presentation-origin-x",String(active.x*100)+"%");
      node.style.setProperty("--native-presentation-origin-y",String(active.y*100)+"%");
      if(!media.paused)frame=requestAnimationFrame(paint);
    };
    const refresh=()=>{cancelAnimationFrame(frame);paint();};
    // Treat the decoded media clock as authoritative even during manual scrubbing, discrete video frame updates, or a paused seek. Use a single playback controller above, without a second HTML autoplay request racing pause.
    const mediaEvents=["play","pause","seeking","seeked","timeupdate","loadedmetadata"] as const;
    for(const event of mediaEvents)media.addEventListener(event,refresh);
    paint();
    return ()=>{cancelAnimationFrame(frame);for(const event of mediaEvents)media.removeEventListener(event,refresh);for(const name of ["x","y","opacity","scale","pointer-inverse-scale","origin-x","origin-y"])node.style.removeProperty("--native-presentation-"+name);};
  },[annotation,effectActive,nativeAnnotations]);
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
    {/* Exact owner-supplied presentation hardware is separate from the unchanged native capture and its actual runtime. */}
    <DemoFrame className="w-full" size="md" stageClassName="native-landscape-shell">
    <div ref={stage} className="native-landscape-stage" data-device-platform={entry.device.platform} data-focus={focused?"true":"false"} data-native-presentation={effectActive?"true":"false"}>
      <NativeDeviceFrame kind="detail" framed={framed} sourceWidth={entry.width} sourceHeight={entry.height} sourcePlatform={entry.device.platform}>
      {hasEntered&&entry.thumbnail&&!mediaReady&&!browserControls&&<img className="native-video-rest-poster" data-native-rest-poster src={"./native-videos/"+entry.thumbnail.poster.file} alt="" aria-hidden="true" decoding="async"/>}
      <video
        ref={video}
        aria-label={playerLabel}
        aria-describedby="native-recording-interaction"
        className={!mediaReady&&!browserControls?"native-video-awaiting-frame":undefined}
        data-media-ready={mediaReady?"true":"false"}
        src={hasEntered&&formatKnown?"./native-videos/"+(preferWebM&&entry.webm?entry.webm.file:entry.file):undefined}
        preload={hasEntered?"metadata":"none"}
        poster={hasEntered&&entry.thumbnail?"./native-videos/"+entry.thumbnail.poster.file:undefined}
        muted
        playsInline
        loop={prefKnown&&!reduced}
        controls={browserControls}
        onLoadStart={()=>{setMediaReady(false);setPosition(0);setSeekEnd(0);setMediaDuration(null);}}
        onDurationChange={updateMediaTime}
        onLoadedMetadata={updateMediaTime}
        onLoadedData={()=>{setMediaReady(true);updateMediaTime();}}
        onCanPlay={()=>{setMediaReady(true);updateMediaTime();}}
        onProgress={updateMediaTime}
        onTimeUpdate={updateMediaTime}
        onSeeked={updateMediaTime}
        onError={()=>{if(preferWebM){setPreferWebM(false);return;}onFailure();}}
        onPlay={()=>{if(!video.current?.paused){setPlaying(true);setPlayDenied(false);setManualPaused(false);}}}
        onPause={()=>{setPlaying(false);updateMediaTime();if(programmaticPause.current){programmaticPause.current=false;}else if(visible){setManualPaused(true);}}}
        onEnded={()=>{setPlaying(false);if(reduced)setManualPaused(true);}}
      />
      {annotation&&!annotation.nativeMarker&&<div aria-hidden="true" className="native-presentation-pointer"/>}
      {!hasEntered&&<div className="native-video-wait" role="status">Recording loads when visible</div>}
      </NativeDeviceFrame>
    </div>
    </DemoFrame>
    <div className="native-video-control-row">
      <button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" onClick={toggle} disabled={!hasEntered}>{playing?"Pause recording":"Play recording"}</button>
      <button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" aria-pressed={framed} aria-label="Provided phone bezel" onClick={()=>{setFramed(x=>!x);setFocused(false);}}>{framed?"Provided bezel on":"Show provided bezel"}</button>
      <button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" aria-pressed={focused} aria-label="Focus component" onClick={()=>setFocused(v=>!v)}>{focused?"Show full source":"Focus component"}</button>
      {annotation&&<button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" disabled={reduced} aria-pressed={presentation&&!reduced} onClick={()=>setPresentation(v=>!v)}>{presentation&&!reduced?"Hide guided motion":"Show guided motion"}</button>}
      <button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" aria-pressed={browserControls} onClick={()=>setBrowserControls(v=>!v)}>{browserControls?"Hide browser controls":"Show browser controls"}</button>
      <span className="span-setup">{formatDuration(durationSeconds*1000)} · Muted · {preferWebM?"WebM VP9":"MP4"}</span>
    </div>
    <div className="native-video-timeline">
      <label className="sr-only" htmlFor="native-recording-seek">Seek recording</label>
      <input id="native-recording-seek" aria-label="Seek recording" type="range" min={0} max={Math.max(.1,seekEnd)} step={.1} value={Math.min(position,Math.max(.1,seekEnd))} disabled={!hasEntered||seekEnd<.1} aria-describedby={seekEnd<.1?"native-seek-status":undefined} aria-valuetext={timeLabel(position,true)+" of "+timeLabel(durationSeconds,true)} onChange={event=>seek(Number(event.target.value))}/>
      <span className="span-setup" aria-hidden="true">{timeLabel(position)} / {timeLabel(durationSeconds)}</span>
    </div>
    {seekEnd<.1&&<p id="native-seek-status" className="span-setup text-center">Seeking becomes available if the browser exposes a seekable range. Play/Pause and source downloads remain available.</p>}
    {hasEntered&&!mediaReady&&<p className="span-setup text-center" role="status">{playing?"Loading the native frame…":"Verified poster shown until playback."}</p>}
    {annotation&&<><p className="span-setup text-center">{reduced?"Guided motion disabled by reduced-motion preference.":annotation.nativeMarker?"Guided focus · original captured marker preserved":"Illustrative pointer and guided focus"} · {nativeAnchors?.length?`${nativeAnchors.length} captured native SDK input receipt${nativeAnchors.length===1?"":"s"}, recording clock aligned`:`observed response ${Math.round(annotation.responseMs)/1000}s`}.</p><details className="span-setup text-center"><summary>Guided presentation details</summary><p>Content zoom{annotation.nativeMarker?" (no duplicate cursor)":" and plain translucent grey pointer"} {nativeAnchors?.length?"follow actual native SDK input receipt coordinates aligned to the original Winscope recording clock, not a measured compositor onset; the approach/zoom remain illustrative.":"follow the observed native response inside the fixed frame, not measured physical touch dispatch timestamps."} These are website presentation. Native recording bytes remain unchanged.</p></details></>}
    {focused&&<p className="span-setup text-center">Zoomed center of actual source content inside the presentation frame; original source media remains unchanged.</p>}
    {playDenied&&<p className="span-setup text-center" role="status">Autoplay is unavailable. Press Play recording.</p>}
    <div className="native-video-evidence">
      <b>{nativeFrameworkLabels[entry.framework]} · Native screen recording</b><p className="span-setup">{framed?"Exact owner-supplied phone bezel is presentation only; source pixels and aspect ratio remain unchanged.":"Unframed native source presentation."} The verified runtime device is shown below.</p>
      <p className="span-setup">{entry.device.name} · {entry.device.platform==="ios"?"iOS":"Android"} {entry.device.osVersion} · {entry.device.simulator?(entry.device.platform==="android"?"Emulator":"Simulator"):"Physical device"}</p><p className="span-setup">Recorded environment: {entry.theme?(entry.theme==="dark"?"Dark":"Light"):"not separately documented"} · {entry.themeRecapture?"Fresh actual theme recapture":"Legacy source capture"}. The website appearance does not recolor this actual native recording.</p>
      {entry.themeRecapture&&<div className="span-setup" data-fresh-theme-evidence><b>Fresh recorded theme proof:</b> {entry.themeRecapture.actualThemeConfiguration}. {entry.themeRecapture.actualAppearanceVerification}. <a className="span-source" href={entry.themeRecapture.implementationSourceUrl}>Actual capture implementation ↗</a> · <a className="span-source" href={entry.themeRecapture.exampleSourceUrl}>Actual capture example source ↗</a></div>}
      <p id="native-recording-interaction" className="span-setup"><b>Captured behavior:</b> {entry.themeRecapture&&entry.captureDetails?readableCaptureState(entry.captureDetails.assertedBefore)+" → "+readableCaptureState(entry.captureDetails.assertedAfter):entry.interaction}</p>
      <div className="flex flex-wrap gap-3 text-sm">
        <a className="span-source" href={"https://github.com/rsmp15/span/commit/"+entry.sourceCommit}>Recording revision {entry.sourceCommit.slice(0,8)} ↗</a>
        {entry.implementationCommit&&<a className="span-source" href={"https://github.com/rsmp15/span/commit/"+entry.implementationCommit}>Verified implementation {entry.implementationCommit.slice(0,8)} ↗</a>}
        <a className="span-source" href={entry.sourceRun}>Capture run ↗</a><a className="span-source" href={"./native-videos/"+entry.file} download>{entry.captureDetails?.nativeRawCompatibility?"Compatibility MP4 ↓":"Original MP4 ↓"}</a>{entry.captureDetails?.nativeRawCompatibility&&<a className="span-source" href={"./native-videos/"+entry.captureDetails.nativeRawCompatibility.sourceFile} download>Original native MOV ↓</a>}
      </div>
      {entry.captureNote&&<p className="span-setup">{entry.captureNote}</p>}
      {entry.captureDetails&&<details className="span-setup mt-2"><summary>Captured state and evidence</summary>{entry.themeRecapture&&<p>Original reported interaction: {entry.interaction}</p>}<p>Before: {entry.captureDetails.assertedBefore} · After: {entry.captureDetails.assertedAfter}</p><p>Actual source method: {entry.captureDetails.recording.method}; distinct decoded frames: {entry.captureDetails.recording.distinctDecodedFrames}.</p>{entry.captureDetails.recording.originalPresentationFrameCount!==undefined&&<p>Original captured presentation frame count preserved: {entry.captureDetails.recording.originalPresentationFrameCount}; H.264 timestamp quantization maximum {entry.captureDetails.recording.maxOriginalPresentationPtsErrorMs}ms{entry.captureDetails.recording.maxSampleTimestampErrorMs!=null?"; measured framebuffer sample rounding "+entry.captureDetails.recording.maxSampleTimestampErrorMs+"ms":""}. No artificial final hold.</p>}{entry.webm?.timelineVerification&&<p>VP9 alternative: {entry.webm.timelineVerification.frameCount} decoded frames verified against the canonical MP4; maximum presentation timestamp delta {entry.webm.timelineVerification.maxTimestampDeltaUs}µs{entry.webm.timelineVerification.maxTimestampDeltaUs===0?" (exact timestamp equality)":" (WebM millisecond container quantization; no frames added or removed)"}.</p>}{entry.captureDetails.gestureSequenceBoundsPx&&<p>Actual source action bounds in recorded order ({entry.captureDetails.gestureSequenceBoundsPx.length} actions): {entry.captureDetails.gestureSequenceBoundsPx.map(bounds=>"("+bounds.join(", ")+")").join(" → ")}. Coordinates describe the captured device targets, not measured input timing.</p>}{entry.captureDetails.gesturePathDevicePx&&entry.captureDetails.gestureDeviceSizePx&&<p>Actual source swipe endpoints: ({entry.captureDetails.gesturePathDevicePx[0]}, {entry.captureDetails.gesturePathDevicePx[1]}) → ({entry.captureDetails.gesturePathDevicePx[2]}, {entry.captureDetails.gesturePathDevicePx[3]}) in the {entry.captureDetails.gestureDeviceSizePx[0]}×{entry.captureDetails.gestureDeviceSizePx[1]} native device coordinate space, not an exact recorded touch timeline.</p>}{mediaDuration!==null&&Math.abs(mediaDuration-expectedDuration)>.01&&<p>Current browser timeline: {mediaDuration.toFixed(3)}s; container duration: {expectedDuration.toFixed(3)}s. Seek controls follow the browser’s available decoded range.</p>}{entry.captureDetails.gestureDispatchSecondsAfterHostRecordStart!==undefined&&<p>Host-relative gesture dispatch: {entry.captureDetails.gestureDispatchSecondsAfterHostRecordStart.toFixed(3)}s after capture start (not an exact decoded media PTS).</p>}{nativeAnchors?.length?<p>Actual input receipts: {nativeAnchors.map(a=>`(${a.devicePointPx.join(", ")}) at ${a.atSeconds.toFixed(3)}s, clock agreement ≤ ${a.clockAgreementMaxNs}ns`).join(" · ")}. SDK DOWN delivery brackets preserved; not compositor onset or measured animation parity.</p>:null}<p>Before screenshot SHA‑256: <code className="native-video-checksum">{entry.captureDetails.beforeSha256}</code></p><p>After screenshot SHA‑256: <code className="native-video-checksum">{entry.captureDetails.afterSha256}</code></p>{entry.captureDetails.apkSourceRun&&<><a className="span-source" href={"https://github.com/rsmp15/span/actions/runs/"+entry.captureDetails.apkSourceRun}>Exact immutable source APK build ↗</a><p>Source APK SHA‑256: <code className="native-video-checksum">{entry.captureDetails.apkSha256}</code></p><p>Capture harness revision: <code className="native-video-checksum">{entry.captureDetails.captureHarnessCommit}</code></p></>}{entry.captureDetails.sourceBuildRun&&<><a className="span-source" href={entry.captureDetails.sourceBuildRun}>Exact source APK build ↗</a><p>Immutable APK artifact {entry.captureDetails.sourceBuildArtifact} · SHA‑256: <code className="native-video-checksum">{entry.captureDetails.sourceApkSha256}</code></p><p>Capture harness revision: <code className="native-video-checksum">{entry.captureDetails.captureHarnessCommit}</code></p></>}{entry.captureDetails.nativeRawCompatibility&&<><p>Original native AVC sample extent: {(entry.captureDetails.nativeRawCompatibility.nativeMediaTicks/600).toFixed(3)}s. Native movie and edit headers originally declared {(entry.captureDetails.nativeRawCompatibility.originalMovieTicks/600).toFixed(3)}s; compatibility packaging reconciles their bookkeeping duration to the true unchanged native sample timeline. Only file brand and three duration metadata fields changed. All {entry.captureDetails.nativeRawCompatibility.frameCount} original encoded packets, decoded pixel hashes and presentation timestamps verified exactly unchanged. No artificial hold or frame interpolation.{entry.captureDetails.nativeRawCompatibility.nativeFinalDecodeSampleDeltaTicks!==undefined&&<> Reordered final presentation interval: {(entry.captureDetails.nativeRawCompatibility.nativeFinalSampleDurationTicks/600).toFixed(6)}s; that sample’s original decode-table delta: {(entry.captureDetails.nativeRawCompatibility.nativeFinalDecodeSampleDeltaTicks/600).toFixed(6)}s. The native media extent and original source PTS are preserved, not inferred from decode order.</>}</p><p>Original native MOV SHA‑256: <code className="native-video-checksum">{entry.captureDetails.nativeRawCompatibility.rawSha256}</code></p><a className="span-source" href={"./native-videos/"+entry.captureDetails.nativeRawCompatibility.sourceFile} download>Exact original native MOV ↓</a></>}{entry.captureDetails.nativePresentationExtent&&<p>Original source presentation extent: {(entry.captureDetails.nativePresentationExtent.nativeExtentTicks/Number(entry.captureDetails.nativePresentationExtent.sourceTimeBase.split("/")[1])).toFixed(6)}s, including the actual recorded final sample’s {(entry.captureDetails.nativePresentationExtent.nativeFinalSampleDurationTicks/Number(entry.captureDetails.nativePresentationExtent.sourceTimeBase.split("/")[1])).toFixed(6)}s interval. MP4 source bytes are unchanged; VP9 uses the actual presentation intervals rounded to its millisecond container timebase. No artificial hold.</p>}{entry.captureDetails.supplementalStateStill&&<><p>Separate verified native state screenshot: {entry.captureDetails.supplementalStateStill.state}. Not recorded in the moving preview. {entry.captureDetails.supplementalStateStill.rendererProfile}.</p><a className="span-source" href={"./native-videos/"+entry.captureDetails.supplementalStateStill.file} download>Original cleared-state screenshot ↓</a><p>Supplemental screenshot SHA‑256: <code className="native-video-checksum">{entry.captureDetails.supplementalStateStill.sha256}</code></p></>}{entry.captureDetails.recording.containerTimingCorrection&&<><p>Container metadata correction only: original reported {entry.captureDetails.recording.containerTimingCorrection.originalDurationMs}ms, corrected {entry.captureDetails.recording.containerTimingCorrection.correctedDurationMs}ms. All {entry.captureDetails.recording.containerTimingCorrection.frameCount} decoded frame pixels and presentation timestamps, plus encoded packet payloads and PTS/DTS, verified unchanged; no re-encoding or fabricated frames.</p><p>Original recording SHA‑256: <code className="native-video-checksum">{entry.captureDetails.recording.containerTimingCorrection.originalSha256}</code></p>{entry.captureDetails.containerCorrectionRun&&<a className="span-source" href={entry.captureDetails.containerCorrectionRun}>Container-only verification ↗</a>}</>}{entry.captureDetails.originalArtifactUrl&&<a className="span-source" href={entry.captureDetails.originalArtifactUrl}>Original capture evidence archive ↗</a>}{entry.captureDetails.artifactUrl&&<a className="span-source" href={entry.captureDetails.artifactUrl}>{entry.captureDetails.originalArtifactUrl?"Verified playback and capture evidence archive":"Exact native capture evidence archive"} ↗</a>}</details>}
      <details className="span-setup mt-2"><summary>Recording checksum and dimensions</summary><code className="native-video-checksum">{entry.sha256}</code><p>{entry.width} × {entry.height} · {(entry.bytes/1024/1024).toFixed(2)} MiB</p></details>
    </div>
  </div>;
}

export function NativeVideoPreview({recording,title,fallback,hasWebReference=true}:{recording:RecordingState;title:string;fallback:ReactNode;hasWebReference?:boolean}){
  const [failed,setFailed]=useState(false);
  if(recording.status!=="available"||failed){
    const reason=(failed?"This native recording could not be played.":recording.status==="unavailable"?recording.reason:"Checking for a verified native recording.")+(hasWebReference?" The interactive React reference is shown below, not native footage.":"");
    return <><div className="native-video-notice" role="status" data-native-video-unavailable={recording.status==="unavailable"||failed?"true":undefined}>{reason}</div>{fallback}</>;
  }
  return <NativeRecording entry={recording.entry} title={title} onFailure={()=>setFailed(true)}/>;
}
