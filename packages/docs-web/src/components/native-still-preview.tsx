"use client";
import stillManifest from "../native-stills.json";
import {DemoFrame} from "./demo-frame";
import {useState} from "react";
import {NativeDeviceFrame} from "./native-device-frame";
import {nativeFrameworkLabels,type NativeFramework} from "../native-video-manifest";
export type NativeStillEntry={componentId:string;framework:NativeFramework;file:string;sourceCommit:string;sourceRun:string;device:{platform:"android"|"ios";name:string;simulator:boolean};caption:string;bytes:number;width:number;height:number;sha256:string;artifactId:number;artifactSha256:string;artifactUrl?:string;apkSourceRun?:string;apkSha256?:string;captureHarnessCommit?:string;assertedBefore?:string;assertedAfter?:string;thumbnail?:{file:string;width:number;height:number;bytes:number;sha256:string;sourceSha256:string;ssim:number}};
export const nativeStills=stillManifest.stills as NativeStillEntry[];
export function nativeStillFor(component:string,framework:NativeFramework){return nativeStills.find(still=>still.componentId===component&&still.framework===framework);}
export function NativeStillPreview({still}:{still:NativeStillEntry}){
 const [framed,setFramed]=useState(true);
 return <div className="native-recording" data-native-still>
  <DemoFrame className="w-full" size="md" stageClassName="native-landscape-shell">
    <div className="native-landscape-stage" data-device-platform={still.device.platform}>
      <NativeDeviceFrame kind="detail" framed={framed} sourceWidth={still.width} sourceHeight={still.height} sourcePlatform={still.device.platform}>
        <img data-native-still-image className="block size-full object-contain" src={"./native-stills/"+still.file} alt={still.caption} width={still.width} height={still.height} decoding="async"/>
      </NativeDeviceFrame>
    </div>
  </DemoFrame>
  <div className="native-video-control-row"><button type="button" className="docs-pill docs-pill-segment h-8 px-4 text-sm" aria-pressed={framed} aria-label="Provided phone bezel" onClick={()=>setFramed(x=>!x)}>{framed?"Provided bezel on":"Show provided bezel"}</button></div>
  <div className="native-video-evidence">
   <b>{nativeFrameworkLabels[still.framework]} · Native screenshot (still image)</b>
   <p className="span-setup">{still.device.name} · {still.device.platform==="ios"?"iOS":"Android"} · {still.width} × {still.height}. This is a verified native still, not moving footage. {framed?"Exact owner-supplied phone bezel is presentation only; original screenshot aspect and pixels unchanged.":"Unframed source screenshot."}</p>
   <p className="span-setup">{still.caption}</p>
   {still.assertedBefore&&still.assertedAfter&&<p className="span-setup">Native asserted state: {still.assertedBefore} → {still.assertedAfter}</p>}
   <div className="flex flex-wrap gap-3 text-sm"><a className="span-source" href={"https://github.com/rsmp15/span/commit/"+still.sourceCommit}>Source revision {still.sourceCommit.slice(0,8)} ↗</a><a className="span-source" href={still.sourceRun}>Native verification run ↗</a>{still.artifactUrl&&<a className="span-source" href={still.artifactUrl}>Exact source evidence archive ↗</a>}<a className="span-source" href={"./native-stills/"+still.file} download>Original screenshot ↓</a></div>
   <details className="span-setup mt-2"><summary>Screenshot and source archive checksums</summary><p>Screenshot SHA‑256: <code className="native-video-checksum">{still.sha256}</code></p><p>Source archive SHA‑256: <code className="native-video-checksum">{still.artifactSha256}</code></p>{still.apkSourceRun&&<p>Immutable native APK build <a className="span-source" href={"https://github.com/rsmp15/span/actions/runs/"+still.apkSourceRun}>run {still.apkSourceRun} ↗</a> · APK SHA‑256: <code className="native-video-checksum">{still.apkSha256}</code> · capture harness <a className="span-source" href={"https://github.com/rsmp15/span/commit/"+still.captureHarnessCommit}>{still.captureHarnessCommit?.slice(0,8)} ↗</a></p>}</details>
  </div>
 </div>;
}
