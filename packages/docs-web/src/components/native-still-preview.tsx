"use client";
import stillManifest from "../native-stills.json";
import {DemoFrame} from "./demo-frame";
import {nativeFrameworkLabels,type NativeFramework} from "../native-video-manifest";
export type NativeStillEntry={componentId:string;framework:NativeFramework;file:string;sourceCommit:string;sourceRun:string;device:{platform:"android"|"ios";name:string;simulator:boolean};caption:string;bytes:number;width:number;height:number;sha256:string;artifactId:number;artifactSha256:string};
export const nativeStills=stillManifest.stills as NativeStillEntry[];
export function nativeStillFor(component:string,framework:NativeFramework){return nativeStills.find(still=>still.componentId===component&&still.framework===framework);}
export function NativeStillPreview({still}:{still:NativeStillEntry}){
 return <div className="native-recording" data-native-still>
  <DemoFrame className="w-full" size="md" stageClassName="native-landscape-shell">
    <div className="native-landscape-stage" data-device-platform={still.device.platform}>
      <div className="native-phone-frame" style={{aspectRatio:still.width+"/"+still.height}}>
        <div className="native-device-screen"><img className="block size-full object-contain" src={"./native-stills/"+still.file} alt={still.caption} width={still.width} height={still.height} decoding="async"/></div>
      </div>
    </div>
  </DemoFrame>
  <div className="native-video-evidence">
   <b>{nativeFrameworkLabels[still.framework]} · Native screenshot (still image)</b>
   <p className="span-setup">{still.device.name} · {still.width} × {still.height}. No native video for this component yet.</p>
   <p className="span-setup">{still.caption}</p>
   <div className="flex flex-wrap gap-3 text-sm"><a className="span-source" href={"https://github.com/rsmp15/span/commit/"+still.sourceCommit}>Source revision {still.sourceCommit.slice(0,8)} ↗</a><a className="span-source" href={still.sourceRun}>Native verification run ↗</a><a className="span-source" href={"./native-stills/"+still.file} download>Original screenshot ↓</a></div>
   <details className="span-setup mt-2"><summary>Screenshot checksum</summary><code className="native-video-checksum">{still.sha256}</code></details>
  </div>
 </div>;
}
