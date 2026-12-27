"use client";

import {useEffect,useRef,useState,type CSSProperties,type ReactNode} from "react";
import nativeIslandVerifiedShas from "../native-island-verified-shas.json";

/** The owner-supplied hardware is unchanged; the mask is derived from its connected transparent screen only. */
export const suppliedDeviceBezel="./frames/user-iphone-bezel.png";
export const suppliedScreenMask="./frames/user-iphone-screen-mask.png";
const frameAspect="1350/2760";
const apertureRatio=1206/2622;
const nativeIslandHashes=new Set(nativeIslandVerifiedShas);
type Props={kind:"gallery"|"detail";sourceWidth:number;sourceHeight:number;sourcePlatform:"ios"|"android";sourceTheme?:string;sourceIdentity?:string;framed?:boolean;guided?:boolean;style?:CSSProperties;children:ReactNode};

/** Use actual native image or decoded video edge samples for a neutral letterbox matte, never invented phone UI. */
function edgeMatte(media:HTMLImageElement|HTMLVideoElement):string|null{
 try{
  const canvas=document.createElement("canvas");canvas.width=32;canvas.height=64;
  const ctx=canvas.getContext("2d",{willReadFrequently:true});if(!ctx)return null;
  ctx.drawImage(media,0,0,32,64);const pixels=ctx.getImageData(0,0,32,64).data,levels:number[]=[];
  const sample=(x:number,y:number)=>{const i=(y*32+x)*4;if(pixels[i+3]<240)return;const r=pixels[i],g=pixels[i+1],b=pixels[i+2];
   // Edge luminance only: avoid carrying colorful native content into the presentation matte.
   levels.push(Math.round((r+g+b)/3));};
  for(let y=6;y<58;y++)for(const x of [1,2,29,30])sample(x,y);
  for(let x=4;x<28;x++)for(const y of [1,2,61,62])sample(x,y);
  if(levels.length<100)return null;levels.sort((a,b)=>a-b);
  const n=levels[Math.floor(levels.length/2)];return "rgb("+n+", "+n+", "+n+")";
 }catch{return null;}
}
export function NativeDeviceFrame({kind,sourceWidth,sourceHeight,sourcePlatform,sourceTheme,sourceIdentity,framed=true,guided=false,style,children}:Props){
 const ratio=sourceWidth/sourceHeight;
 const content=useRef<HTMLDivElement>(null);
 const [matte,setMatte]=useState<{identity:string|undefined;color:string}|null>(null);
 // Fit unchanged native source inside the actual 1206×2622 transparent screen. Never stretch or crop the recording.
 const fit:CSSProperties=!framed?{width:"100%",height:"100%"}:ratio<=apertureRatio?{width:(ratio/apertureRatio*100)+"%",height:"100%"}:{width:"100%",height:(apertureRatio/ratio*100)+"%"};
 const mismatch=framed&&Math.abs(ratio/apertureRatio-1)>.005;
 // Only exact native recording digests with measured genuine wider iOS islands use the source island.
 const nativeIsland=Boolean(framed&&sourcePlatform==="ios"&&sourceIdentity&&nativeIslandHashes.has(sourceIdentity));
 const actualMatte=matte?.identity===sourceIdentity?matte?.color:null;
 useEffect(()=>{
  const el=content.current;if(!el||!mismatch)return;
  let done=false,stopped=false;
  const inspect=()=>{
   if(done||stopped)return;
   const media=[...el.querySelectorAll<HTMLImageElement|HTMLVideoElement>("img,video")].find(x=>x instanceof HTMLVideoElement?x.readyState>=2&&x.videoWidth>0:x.complete&&x.naturalWidth>0);
   if(!media)return;
   const color=edgeMatte(media);if(!color)return;done=true;setMatte({identity:sourceIdentity,color});
  };
  el.addEventListener("load",inspect,true);el.addEventListener("loadeddata",inspect,true);
  const observer=new MutationObserver(inspect);observer.observe(el,{childList:true,subtree:true,attributes:true,attributeFilter:["src","data-media-ready"]});
  inspect();return ()=>{stopped=true;observer.disconnect();el.removeEventListener("load",inspect,true);el.removeEventListener("loadeddata",inspect,true);};
 },[mismatch,sourceIdentity]);
 const frameStyle={aspectRatio:framed?frameAspect:sourceWidth+"/"+sourceHeight,"--native-letterbox-matte":actualMatte??(sourceTheme==="light"?"rgb(245, 245, 245)":"rgb(10, 10, 10)"),...style} as CSSProperties;
 return <div className={kind==="gallery"?"native-thumbnail-phone":"native-phone-frame"} data-supplied-bezel={framed?"true":"false"} data-presentation-frame={framed?"provided":"unframed"} data-source-platform={sourcePlatform} data-island-presentation={nativeIsland?"recorded-native":"provided-hardware"} data-native-source-identity={sourceIdentity} data-native-fit={mismatch?"source-aspect":"matching-aperture"} data-native-matte-source={actualMatte?"actual-edge":sourceTheme?"recorded-theme":"neutral"} data-guided-thumb={kind==="gallery"?(guided?"true":"false"):undefined} style={frameStyle}>
  <div className="native-device-screen"><div ref={content} className="native-device-content" style={fit}>{children}</div></div>
  {framed&&<img className="native-device-bezel" src={suppliedDeviceBezel} alt="" aria-hidden="true" width={1350} height={2760} loading={kind==="gallery"?"lazy":"eager"} decoding="async" data-owner-supplied-bezel/>}
 </div>;
}
