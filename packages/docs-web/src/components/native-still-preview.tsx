"use client";
import stillManifest from "../native-stills.json";
import {DemoFrame} from "./demo-frame";
import {nativeFrameworkLabels,type NativeFramework} from "../native-video-manifest";
export type NativeStillEntry={componentId:string;framework:NativeFramework;file:string;sourceCommit:string;sourceRun:string;device:{platform:"android"|"ios";name:string;simulator:boolean};caption:string;bytes:number;width:number;height:number;sha256:string;artifactId:number;artifactSha256:string;artifactUrl?:string;thumbnail?:{file:string;width:number;height:number;bytes:number;sha256:string;sourceSha256:string;ssim:number}};
export const nativeStills=stillManifest.stills as NativeStillEntry[];
export function nativeStillFor(component:string,framework:NativeFramework){return nativeStills.find(still=>still.componentId===component&&still.framework===framework);}
export function NativeStillPreview({still}:{still:NativeStillEntry}){
 const suppliedBezel=still.device.platform==="ios";
 return <div className="native-recording" data-native-still>
  <DemoFrame className="w-full" size="md" stageClassName="native-landscape-shell">
    <div className="native-landscape-stage" data-device-platform={still.device.platform}>
      <div className="native-phone-frame" data-supplied-bezel={suppliedBezel?"true":undefined} style={{aspectRatio:suppliedBezel?"1350/2760":still.width+"/"+still.height}}>
        <div className="native-device-screen"><img data-native-still-image className="block size-full object-contain" src={"./native-stills/"+still.file} alt={still.caption} width={still.width} height={still.height} decoding="async"/></div>
        {suppliedBezel&&<img className="native-device-bezel" src="./frames/user-iphone-bezel.png" alt="" aria-hidden="true" decoding="async"/>}
      </div>
    </div>
  </DemoFrame>
  <div className="native-video-evidence">
   <b>{nativeFrameworkLabels[still.framework]} · Native screenshot (still image)</b>
   <p className="span-setup">{still.device.name} · {still.width} × {still.height}. This is a verified native still, not moving footage.{suppliedBezel?" User-supplied iPhone bezel presents the unchanged screenshot.":""}</p>
   <p className="span-setup">{still.caption}</p>
   <div className="flex flex-wrap gap-3 text-sm"><a className="span-source" href={"https://github.com/rsmp15/span/commit/"+still.sourceCommit}>Source revision {still.sourceCommit.slice(0,8)} ↗</a><a className="span-source" href={still.sourceRun}>Native verification run ↗</a>{still.artifactUrl&&<a className="span-source" href={still.artifactUrl}>Exact source evidence archive ↗</a>}<a className="span-source" href={"./native-stills/"+still.file} download>Original screenshot ↓</a></div>
   <details className="span-setup mt-2"><summary>Screenshot and source archive checksums</summary><p>Screenshot SHA‑256: <code className="native-video-checksum">{still.sha256}</code></p><p>Source archive SHA‑256: <code className="native-video-checksum">{still.artifactSha256}</code></p></details>
  </div>
 </div>;
}
