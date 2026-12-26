import verifiedPins from "./native-video-pins.json";
import capturePins from "./native-video-capture-pins.json";
import componentPins from "./native-video-component-pins.json";
export type NativeFramework = "flutter" | "swiftui" | "kotlin";
export type NativeVideoDevice = {platform:"android"|"ios";name:string;osVersion:string;simulator:boolean};
export type ThumbnailAsset = {file:string; width:number; height:number; bytes:number; sha256:string};
export type NativeWebM = ThumbnailAsset & {codec:"vp9"; durationMs:number;sourceSha256:string;ssim:number;purpose:"smaller"|"compatibility"};
export type NativeThumbnail = {poster:ThumbnailAsset; animation?:ThumbnailAsset; durationMs?:number; sourceSha256:string};
export type NativeVideoEntry = {
  componentId:string; framework:NativeFramework; file:string;
  sourceCommit:string; sourceRun:string; implementationCommit?:string; captureNote?:string; device:NativeVideoDevice;
  interaction:string; durationMs:number; width:number; height:number;
  bytes:number; sha256:string; capturedAt?:string; theme?:"light"|"dark"; thumbnail?:NativeThumbnail; webm?:NativeWebM;
};
export type NativeManifest = {schemaVersion:1;videos:NativeVideoEntry[]};
export const nativeFrameworkLabels:Record<NativeFramework,string> = {
  flutter:"Flutter", swiftui:"SwiftUI", kotlin:"Kotlin Compose",
};
const isText = (value:unknown,min:number,max:number):value is string =>
  typeof value==="string" && value.trim().length>=min && value.length<=max;
const intIn = (value:unknown,min:number,max:number):value is number =>
  Number.isInteger(value) && Number(value)>=min && Number(value)<=max;
export function isVerifiedVideo(value:unknown,componentIds:Set<string>): value is NativeVideoEntry {
  if(!value||typeof value!=="object")return false;
  const entry=value as NativeVideoEntry;
  if(!["flutter","swiftui","kotlin"].includes(entry.framework)||!componentIds.has(entry.componentId))return false;
  if(entry.file!==entry.framework+"/"+entry.componentId+".mp4")return false;
  const captures=(capturePins as Partial<Record<NativeFramework,{captureCommit:string;implementationCommit:string;sourceRun:string}[]>>)[entry.framework]??[];
  const base=(componentPins as Record<string,Partial<Record<NativeFramework,string>>>)[entry.componentId]?.[entry.framework]??verifiedPins[entry.framework];
  const approved=entry.sourceCommit===base||captures.some(capture=>entry.sourceCommit===capture.captureCommit&&entry.implementationCommit===base&&capture.implementationCommit===base&&entry.sourceRun===capture.sourceRun);
  if(!approved||!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/[0-9]+$/.test(entry.sourceRun))return false;
  if(entry.implementationCommit!==undefined&&entry.implementationCommit!==base)return false;
  if(entry.captureNote!==undefined&&!isText(entry.captureNote,4,300))return false;
  const device=entry.device;
  if(!device||!["android","ios"].includes(device.platform)||!isText(device.name,1,100)||!isText(device.osVersion,1,40)||typeof device.simulator!=="boolean")return false;
  if((entry.framework==="swiftui"&&device.platform!=="ios")||(entry.framework==="kotlin"&&device.platform!=="android"))return false;
  if(!isText(entry.interaction,4,400)||!intIn(entry.durationMs,500,60000)||!intIn(entry.width,240,2160)||!intIn(entry.height,240,3840)||!intIn(entry.bytes,1024,25000000)||!/^[a-f0-9]{64}$/.test(entry.sha256))return false;
  if(entry.capturedAt!==undefined&&(typeof entry.capturedAt!=="string"||Number.isNaN(Date.parse(entry.capturedAt))))return false;
  if(entry.theme!==undefined&&!["light","dark"].includes(entry.theme))return false;
  if(entry.webm!==undefined){
    const w=entry.webm;
    if(!w||w.file!==entry.framework+"/"+entry.componentId+".webm"||w.codec!=="vp9"||w.sourceSha256!==entry.sha256||w.width!==entry.width||w.height!==entry.height||!intIn(w.durationMs,500,60000)||Math.abs(w.durationMs-entry.durationMs)>Math.max(150,entry.durationMs*.02)||!["smaller","compatibility"].includes(w.purpose)||!intIn(w.bytes,1024,w.purpose==="smaller"?Math.floor(entry.bytes*.85):Math.min(25000000,Math.max(25000,entry.bytes*2)))||!/^[a-f0-9]{64}$/.test(w.sha256)||!Number.isFinite(w.ssim)||w.ssim<.97||w.ssim>1)return false;
  }
  if(entry.thumbnail!==undefined){
    const t=entry.thumbnail;
    const valid=(a:ThumbnailAsset,suffix:string,limit:number)=>a&&a.file===entry.framework+"/"+entry.componentId+suffix+".webp"&&intIn(a.width,64,320)&&intIn(a.height,64,560)&&intIn(a.bytes,100,limit)&&/^[a-f0-9]{64}$/.test(a.sha256);
    if(!t||t.sourceSha256!==entry.sha256||!valid(t.poster,".poster",120000))return false;
    if(t.animation!==undefined&&(!valid(t.animation,".animated",400000)||!intIn(t.durationMs,250,10000)||t.poster.width!==t.animation.width||t.poster.height!==t.animation.height))return false;
    if(t.animation===undefined&&t.durationMs!==undefined)return false;
  }
  return true;
}
export function parseNativeManifest(value:unknown,componentIds:Set<string>): NativeManifest {
  if(!value||typeof value!=="object"||(value as NativeManifest).schemaVersion!==1||!Array.isArray((value as NativeManifest).videos))throw Error("Invalid native recording manifest");
  const entries=(value as NativeManifest).videos;
  if(entries.length>componentIds.size*3)throw Error("Too many native recordings");
  const seen=new Set<string>();
  for(const entry of entries){
    if(!isVerifiedVideo(entry,componentIds))throw Error("Unverified native recording metadata");
    const key=entry.framework+"/"+entry.componentId;
    if(seen.has(key))throw Error("Duplicate native recording");
    seen.add(key);
  }
  return {schemaVersion:1,videos:entries};
}
