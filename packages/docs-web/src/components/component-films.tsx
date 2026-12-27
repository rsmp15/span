"use client";

import {useEffect, useRef, useState} from "react";
import {ChevronDown, Pause, Play, RotateCcw} from "lucide-react";
import type {NativeVideoEntry, NativeFramework} from "../native-video-manifest";

const features = [
  ["switch", "Switch"], ["accordion", "Accordion"], ["motion-add-to-cart", "Add to cart"],
  ["checkbox", "Checkbox"], ["tabs", "Tabs"], ["select", "Select"]
] as const;
const platforms = [
  ["flutter", "Flutter", "Android"], ["swiftui", "SwiftUI", "iOS"], ["kotlin", "Compose", "Android"]
] as const;
function film(file:string){return "./demos/"+file;}

// A single pause control for independent clips. Each keeps its original input
// timing. Never speed up a longer demonstration to finish with a shorter one.
function usePlayback(){
  const stage=useRef<HTMLDivElement>(null);
  const [paused,setPaused]=useState<boolean|null>(null);
  const [visible,setVisible]=useState(false);
  const [denied,setDenied]=useState(false);
  useEffect(()=>{
    const pref=matchMedia("(prefers-reduced-motion: reduce)");
    const changed=()=>setPaused(pref.matches);
    changed();
    pref.addEventListener("change",changed);
    const el=stage.current!;
    let intersecting=false;
    const sync=()=>setVisible(intersecting&&!document.hidden);
    const observer=new IntersectionObserver(([item])=>{intersecting=item.intersectionRatio>.05;sync()},{threshold:[0,.05]});
    observer.observe(el);
    document.addEventListener("visibilitychange",sync);
    return ()=>{pref.removeEventListener("change",changed);observer.disconnect();document.removeEventListener("visibilitychange",sync)};
  },[]);
  useEffect(()=>{
    const nodes=stage.current?.querySelectorAll("video");
    let active=true;
    nodes?.forEach(v=>{
      if(paused===false&&visible&&!denied)void v.play().catch(e=>{if(active&&e.name==="NotAllowedError")setDenied(true)});
      else v.pause();
    });
    return ()=>{active=false};
  },[visible,paused,denied]);
  const stopped=paused!==false||denied;
  function play(restart=false){
    setDenied(false);
    stage.current?.querySelectorAll("video").forEach(v=>{
      if(restart)v.currentTime=0;
      if(restart||stopped)void v.play().catch(e=>{if(e.name==="NotAllowedError")setDenied(true)});
      else v.pause();
    });
    setPaused(!restart&&!stopped);
  }
  const controls=<div className="film-controls">
    <button type="button" aria-label={stopped?"Play demo":"Pause demo"} onClick={()=>play()}>
      {stopped?<Play size={16} fill="currentColor"/>:<Pause size={16} fill="currentColor"/>}
    </button>
    <button type="button" aria-label="Replay demo" onClick={()=>play(true)}><RotateCcw size={17}/></button>
  </div>;
  return {stage,controls};
}

function ComparePhone({framework,label,os,id,title}:{framework:NativeFramework;label:string;os:string;id:string;title:string}){
  const [error,setError]=useState(false);
  const stem=framework+"/"+id;
  return <a href={"?component="+id+"&framework="+framework} aria-label={"Open "+title+" in "+label} className="compare-phone">
    {error?<img className="compare-fallback" src={"./native-videos/"+stem+".poster.webp"} alt=""/>:
    <video loop muted playsInline preload="auto" aria-label={label+" "+title+" on "+os} src={film(stem+".mp4")} onError={()=>setError(true)}/>}
    <span>{label}<small>{os}</small></span>
  </a>
}
function Showcase({id,title,choose}:{id:string;title:string;choose:(id:string)=>void}){
  const {stage,controls}=usePlayback();
  return <div className="compare-stage" ref={stage} role="group" aria-label="Compare native demos">
    <div className="compare-bar">
      <label className="compare-selection">
        <select aria-label="Featured component" value={id} onChange={e=>choose(e.target.value)}>
          {features.map(([value,label])=><option key={value} value={value}>{label}</option>)}
        </select><ChevronDown aria-hidden size={16}/>
      </label>
      {controls}
    </div>
    <div className="compare-row">
      {platforms.map(([framework,label,os])=><ComparePhone key={framework} {...{framework,label,os,id,title}}/>)}
    </div>
  </div>
}
export function LandingIntro(){
  const [ready,setReady]=useState(false);
  useEffect(()=>setReady(true),[]);
  const [id,choose]=useState<string>(features[0][0]);
  const title=features.find(pair=>pair[0]===id)![1];
  return <section id="welcome" className="span-landing">
    <h1>Native UI components for <span>Flutter, SwiftUI and Compose.</span></h1>
    <p>Compare the same component across three SDKs. Open a demo to copy the code and run it in your app.</p>
    <div className="span-landing-actions">
      <a className="span-primary-link" href="./#components">Browse components</a>
      <a className="docs-pill docs-pill-segment" href="./#setup">Get started</a>
    </div>
    {ready?<Showcase key={id} {...{id,title,choose}}/>:<div className="compare-stage" aria-hidden/>}
  </section>
}

export function ComponentFilm({entry,title,onOriginal,onFailure}:{entry:NativeVideoEntry;title:string;onOriginal:()=>void;onFailure:()=>void}){
  const {stage,controls}=usePlayback();
  const player=useRef<HTMLVideoElement>(null);
  const [duration,setDuration]=useState(0);
  const [time,setTime]=useState(0);
  const label=entry.framework==="kotlin"?"Kotlin Compose":entry.framework==="flutter"?"Flutter":"SwiftUI";
  return <div ref={stage} className="component-film" data-film={entry.file}>
    <video ref={player} loop playsInline muted preload="auto" src={film(entry.file)} onTimeUpdate={e=>setTime(e.currentTarget.currentTime)}
      onLoadedMetadata={e=>setDuration(e.currentTarget.duration)} aria-label={title+" in "+label} onError={onFailure}/>
    <div className="film-transport">{controls}
      <input aria-label="Seek demo" type="range" min={0} max={duration||1} step={1/60} value={time}
        onChange={e=>{if(player.current)player.current.currentTime=Number(e.target.value);setTime(Number(e.target.value))}}/>
      <span>{Math.floor(time)}s / {Math.ceil(duration)}s</span>
    </div>
    <div className="film-links"><span>{label} · {entry.device.platform==="ios"?"iOS":"Android"}</span>
      <button type="button" onClick={onOriginal}>Original recording</button>
      <a href={film(entry.file)} download={entry.framework+"-"+entry.componentId+".mp4"}>Download demo</a>
    </div>
  </div>
}
