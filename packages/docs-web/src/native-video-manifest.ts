import verifiedPins from "./native-video-pins.json";
import capturePins from "./native-video-capture-pins.json";
import componentPins from "./native-video-component-pins.json";
export type NativeFramework = "flutter" | "swiftui" | "kotlin";
export type NativeVideoDevice = {platform:"android"|"ios";name:string;osVersion:string;simulator:boolean};
export type ThumbnailAsset = {file:string; width:number; height:number; bytes:number; sha256:string};
export type NativeWebM = ThumbnailAsset & {codec:"vp9"; durationMs:number;sourceSha256:string;ssim:number;timelineVerification?:{frameCount:number;maxTimestampDeltaUs:number};purpose:"smaller"|"compatibility"};
export type NativeThumbnail = {poster:ThumbnailAsset; animation?:ThumbnailAsset; durationMs?:number; sourceSha256:string};
export type NativeContainerTimingCorrection={originalSha256:string;originalDurationMs:number;correctedDurationMs:number;newSha256:string;method:string;allEncodedPacketPayloadHashesAndPtsDtsEqual:true;allDecodedFramePixelHashesAndPtsEqual:true;frameCount:number;oldFinalDecodeSampleDeltaMs:number;newFinalDecodeSampleDeltaMs:number;sttsRowSplit:boolean};
export type NativeRawCompatibility={sourceFile:string;method:string;sourceTimeBase:"1/600";originalMovieTicks:number;nativeMediaTicks:number;nativePtsTicks:number[];nativeFinalSampleDurationTicks:number;containerEdits:({field:"ftyp major/compatible brand";from:"qt  ";to:"isom";offsets:number[]}|{field:string;offset:number;fromTicks:number;toTicks:number})[];allEncodedPacketPayloadHashesAndPtsDtsEqual:true;allDecodedFramePixelHashesAndPtsEqual:true;sameSampleTableBytes:true;rawSha256:string;mp4Sha256:string;rawBytes:number;mp4Bytes:number;frameCount:number;width:number;height:number;bFrames:1;webmPresentationPtsMs:number[];webmPresentationDurationMs:number[]};
export type NativeCaptureDetails={assertedBefore:string;assertedAfter:string;beforeSha256:string;afterSha256:string;artifactId:number;artifactSha256:string;artifactUrl?:string;originalArtifactId?:number;originalArtifactSha256?:string;originalArtifactUrl?:string;containerCorrectionRun?:string;nativeRawCompatibility?:NativeRawCompatibility;apkSourceRun?:string;apkSha256?:string;sourceBuildRun?:string;sourceBuildArtifact?:string;sourceApkSha256?:string;captureHarnessCommit?:string;gestureBoundsPx?:number[];gestureSequenceBoundsPx?:number[][];gesturePathDevicePx?:number[];gestureDeviceSizePx?:number[];secondaryGestureBoundsPx?:number[];gestureDispatchSecondsAfterHostRecordStart?:number;recording:{method:string;nativeSourceDurationMs:number;normalizedDurationMs:number;timelineScale:number;finalFrameHoldMs:number;distinctDecodedFrames:number;sampleCount?:number;sampleElapsedMs?:number[];distinctSourceFrames?:number;captureElapsedMs?:number;encodedBFrames?:0|1;originalPresentationFrameCount?:number;maxOriginalPresentationPtsErrorMs?:number;maxSampleTimestampErrorMs?:number|null;containerTimingCorrection?:NativeContainerTimingCorrection}};
export type NativeVideoEntry = {
  componentId:string; framework:NativeFramework; file:string;
  sourceCommit:string; sourceRun:string; implementationCommit?:string; captureNote?:string; captureDetails?:NativeCaptureDetails; device:NativeVideoDevice;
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
  if(entry.captureDetails){
    const d=entry.captureDetails,r=d.recording;
    if(!isText(d.assertedBefore,1,400)||!isText(d.assertedAfter,1,400)||d.assertedBefore===d.assertedAfter||![d.beforeSha256,d.afterSha256,d.artifactSha256].every(v=>/^[a-f0-9]{64}$/.test(v))||!Number.isSafeInteger(d.artifactId)||d.artifactId<=0||!r||!isText(r.method,4,300)||!intIn(r.nativeSourceDurationMs,1,60000)||r.normalizedDurationMs!==entry.durationMs||r.timelineScale!==1||!intIn(r.finalFrameHoldMs,0,60000)||!intIn(r.distinctDecodedFrames,2,10000))return false;
    if(r.originalPresentationFrameCount!==undefined&&(!intIn(r.originalPresentationFrameCount,2,10000)||r.encodedBFrames!==(d.nativeRawCompatibility?1:0)||typeof r.maxOriginalPresentationPtsErrorMs!=="number"||!Number.isFinite(r.maxOriginalPresentationPtsErrorMs)||r.maxOriginalPresentationPtsErrorMs<0||r.maxOriginalPresentationPtsErrorMs>.5||(r.maxSampleTimestampErrorMs!==null&&(typeof r.maxSampleTimestampErrorMs!=="number"||!Number.isFinite(r.maxSampleTimestampErrorMs)||r.maxSampleTimestampErrorMs<0||r.maxSampleTimestampErrorMs>.5))))return false;
    if(d.nativeRawCompatibility){const c=d.nativeRawCompatibility;
      if(entry.framework!=="swiftui"||r.encodedBFrames!==1||r.finalFrameHoldMs!==0||r.maxOriginalPresentationPtsErrorMs!==0||!d.originalArtifactId||c.sourceFile!=="raw/swiftui/"+entry.componentId+".mov"||!isText(c.method,4,300)||c.sourceTimeBase!=="1/600"||!intIn(c.originalMovieTicks,1,36000000)||!intIn(c.nativeMediaTicks,1,c.originalMovieTicks-1)||Math.round(c.nativeMediaTicks*1000/600)!==entry.durationMs||!intIn(c.nativeFinalSampleDurationTicks,1,c.nativeMediaTicks)||!intIn(c.frameCount,2,10000)||c.frameCount!==r.originalPresentationFrameCount||!Array.isArray(c.nativePtsTicks)||c.nativePtsTicks.length!==c.frameCount||!c.nativePtsTicks.every((v,i,a)=>Number.isSafeInteger(v)&&(i===0?v===0:v>a[i-1]))||(c.nativePtsTicks.at(-1)??-1)+c.nativeFinalSampleDurationTicks!==c.nativeMediaTicks||!Array.isArray(c.containerEdits)||c.containerEdits.length!==4||c.mp4Sha256!==entry.sha256||!/^[a-f0-9]{64}$/.test(c.rawSha256)||c.rawSha256===c.mp4Sha256||c.rawBytes!==entry.bytes||c.mp4Bytes!==entry.bytes||c.width!==entry.width||c.height!==entry.height||c.bFrames!==1||c.allEncodedPacketPayloadHashesAndPtsDtsEqual!==true||c.allDecodedFramePixelHashesAndPtsEqual!==true||c.sameSampleTableBytes!==true||!Array.isArray(c.webmPresentationPtsMs)||!Array.isArray(c.webmPresentationDurationMs)||c.webmPresentationPtsMs.length!==c.frameCount||c.webmPresentationDurationMs.length!==c.frameCount)return false;
      const rounded=c.nativePtsTicks.map(t=>Math.round(t*1000/600));rounded.push(entry.durationMs);if(!c.webmPresentationPtsMs.every((x,i)=>x===rounded[i])||!c.webmPresentationDurationMs.every((x,i)=>Number.isSafeInteger(x)&&x>0&&x===rounded[i+1]-rounded[i]))return false;
    }
    if(d.gestureSequenceBoundsPx!==undefined&&(!Array.isArray(d.gestureSequenceBoundsPx)||d.gestureSequenceBoundsPx.length<2||d.gestureSequenceBoundsPx.length>20||d.gestureSequenceBoundsPx.some(b=>!Array.isArray(b)||b.length!==4||!b.every(Number.isFinite)||b[0]<0||b[1]<0||b[0]>=b[2]||b[1]>=b[3]||b[2]>entry.width||b[3]>entry.height)))return false;
    if(d.apkSourceRun!==undefined&&(!/^\d+$/.test(d.apkSourceRun)||!/^[a-f0-9]{64}$/.test(d.apkSha256??"")||!/^[a-f0-9]{40}$/.test(d.captureHarnessCommit??"")))return false;
    if(d.sourceBuildRun!==undefined&&(!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/.test(d.sourceBuildRun)||!/^\d+$/.test(d.sourceBuildArtifact??"")||!/^[a-f0-9]{64}$/.test(d.sourceApkSha256??"")||!/^[a-f0-9]{40}$/.test(d.captureHarnessCommit??"")))return false;
    if(d.originalArtifactId!==undefined&&(!Number.isSafeInteger(d.originalArtifactId)||d.originalArtifactId<=0||!/^[a-f0-9]{64}$/.test(d.originalArtifactSha256??"")||!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/artifacts\/\d+$/.test(d.originalArtifactUrl??"")))return false;
    if(r.containerTimingCorrection){const c=r.containerTimingCorrection;if(!d.originalArtifactId||!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/.test(d.containerCorrectionRun??"")||!/^[a-f0-9]{64}$/.test(c.originalSha256)||c.newSha256!==entry.sha256||c.originalSha256===entry.sha256||!intIn(c.originalDurationMs,500,60000)||c.correctedDurationMs!==entry.durationMs||!isText(c.method,4,300)||c.allEncodedPacketPayloadHashesAndPtsDtsEqual!==true||c.allDecodedFramePixelHashesAndPtsEqual!==true||!intIn(c.frameCount,2,10000)||!intIn(c.oldFinalDecodeSampleDeltaMs,1,60000)||!intIn(c.newFinalDecodeSampleDeltaMs,1,60000)||typeof c.sttsRowSplit!=="boolean")return false;}
    if(d.artifactUrl!==undefined&&!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/artifacts\/\d+$/.test(d.artifactUrl))return false;
    if(d.gesturePathDevicePx!==undefined){const p=d.gesturePathDevicePx,s=d.gestureDeviceSizePx;if(!Array.isArray(p)||p.length!==4||!p.every(Number.isFinite)||!Array.isArray(s)||s.length!==2||!s.every(x=>Number.isInteger(x)&&x>0)||p[0]<0||p[2]<0||p[0]>s[0]||p[2]>s[0]||p[1]<0||p[3]<0||p[1]>s[1]||p[3]>s[1])return false;}
    for(const bounds of [d.gestureBoundsPx,d.secondaryGestureBoundsPx])if(bounds){if(!Array.isArray(bounds)||bounds.length!==4||!bounds.every(Number.isFinite))return false;const [x1,y1,x2,y2]=bounds;if(x1<0||y1<0||x1>=x2||y1>=y2||x2>entry.width||y2>entry.height)return false;}
  }
  const device=entry.device;
  if(!device||!["android","ios"].includes(device.platform)||!isText(device.name,1,100)||!isText(device.osVersion,1,40)||typeof device.simulator!=="boolean")return false;
  if((entry.framework==="swiftui"&&device.platform!=="ios")||(entry.framework==="kotlin"&&device.platform!=="android"))return false;
  if(!isText(entry.interaction,4,400)||!intIn(entry.durationMs,500,60000)||!intIn(entry.width,240,2160)||!intIn(entry.height,240,3840)||!intIn(entry.bytes,1024,25000000)||!/^[a-f0-9]{64}$/.test(entry.sha256))return false;
  if(entry.capturedAt!==undefined&&(typeof entry.capturedAt!=="string"||Number.isNaN(Date.parse(entry.capturedAt))))return false;
  if(entry.theme!==undefined&&!["light","dark"].includes(entry.theme))return false;
  if(entry.webm!==undefined){
    const w=entry.webm;
    if(!w||w.file!==entry.framework+"/"+entry.componentId+".webm"||w.codec!=="vp9"||w.sourceSha256!==entry.sha256||w.width!==entry.width||w.height!==entry.height||!intIn(w.durationMs,500,60000)||Math.abs(w.durationMs-entry.durationMs)>Math.max(150,entry.durationMs*.02)||!["smaller","compatibility"].includes(w.purpose)||!intIn(w.bytes,1024,w.purpose==="smaller"?Math.floor(entry.bytes*.85):Math.min(25000000,Math.max(25000,entry.bytes*2)))||!/^[a-f0-9]{64}$/.test(w.sha256)||!Number.isFinite(w.ssim)||w.ssim<.97||w.ssim>1)return false;
    if(((['kotlin','flutter'].includes(entry.framework)&&entry.captureDetails)||entry.captureDetails?.nativeRawCompatibility)&&(!w.timelineVerification||!intIn(w.timelineVerification.frameCount,2,10000)||!intIn(w.timelineVerification.maxTimestampDeltaUs,0,entry.framework==="kotlin"?0:500)))return false;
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
