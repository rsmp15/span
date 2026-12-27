// Real Chrome H.264 and VP9 device-recording playback, not a media UI simulation.
import {chromium} from "@playwright/test";
import {readFile,mkdir,writeFile} from "node:fs/promises";
import {createHash} from "node:crypto";
import assert from "node:assert/strict";
import {fileURLToPath} from "node:url";
import {decodedPresentationTimeline} from "./native-frame-timeline.mjs";
const root=new URL("../public/native-videos/",import.meta.url);
const manifest=JSON.parse(await readFile(new URL("manifest.json",root),"utf8"));
const rows=[...manifest.videos,...(manifest.themeVideos??[])].filter(v=>(["kotlin","flutter"].includes(v.framework)&&v.captureDetails)||v.captureDetails?.nativeRawCompatibility||v.themeRecapture);
const output=new URL("../test-output/",import.meta.url);
await mkdir(output,{recursive:true});
const browser=await chromium.launch({headless:true,channel:"chrome",args:["--no-sandbox","--disable-dev-shm-usage"]});
const results=[];
try{
 const page=await browser.newPage({viewport:{width:768,height:1360}});
 for(const e of rows){
  const clips=[{file:e.file,sha256:e.sha256,durationMs:e.durationMs,format:"mp4",mime:"video/mp4",codec:'video/mp4; codecs="avc1.42E01E"'},{...e.webm,format:"webm",mime:"video/webm",codec:'video/webm; codecs="vp9"'}];
  for(const clip of clips){
   const data=await readFile(new URL(clip.file,root));
   assert.equal(createHash("sha256").update(data).digest("hex"),clip.sha256);
   await page.goto("about:blank");
   await page.setContent("<video muted playsinline preload='auto' style='position:fixed;top:0;left:0;width:720px;height:1280px;object-fit:contain;background:#fff'></video>");
   const v=page.locator("video");
   const canPlay=await v.evaluate((v,c)=>v.canPlayType(c),clip.codec);
   assert.ok(canPlay,"Chrome codec support required: "+clip.codec);
   await v.evaluate((v,{data,mime})=>{const bytes=Uint8Array.from(atob(data),c=>c.charCodeAt(0));v.src=URL.createObjectURL(new Blob([bytes],{type:mime}));v.load();},{data:data.toString("base64"),mime:clip.mime});
   await page.waitForFunction(()=>document.querySelector("video")?.readyState>=2||Boolean(document.querySelector("video")?.error));
   const actual=await v.evaluate(v=>({duration:v.duration,width:v.videoWidth,height:v.videoHeight,error:v.error?.message??null}));
   assert.equal(actual.error,null);
   assert.equal(actual.width,e.width);assert.equal(actual.height,e.height);
   const timeline=decodedPresentationTimeline(fileURLToPath(new URL(clip.file,root))),lastFramePTS=timeline.pts.at(-1)/1000,lastSampleEnd=lastFramePTS+timeline.lastSampleDurationUs/1000;
   // Chrome can expose the final display timestamp instead of the final sample extent.
   assert.ok(((e.captureDetails.nativeRawCompatibility||e.captureDetails.nativePresentationExtent)?Math.abs(actual.duration*1000-clip.durationMs):Math.min(Math.abs(actual.duration*1000-clip.durationMs),Math.abs(actual.duration*1000-lastFramePTS),Math.abs(actual.duration*1000-lastSampleEnd)))<=3,"Chrome media timeline mismatch: "+clip.file+" browser="+actual.duration+" report="+clip.durationMs+" lastPTS="+lastFramePTS);
   await v.evaluate(v=>v.play());
   await page.waitForFunction(()=>{const v=document.querySelector("video");return v.currentTime>.15&&!v.paused&&v.getVideoPlaybackQuality().totalVideoFrames>0;});
   await v.evaluate(v=>v.pause());
   const nearEnd=await v.evaluate(async (v,{native,lastPts})=>{const t=native?(lastPts+v.duration)/2:Math.max(0,v.duration-.08);await new Promise((resolve,reject)=>{const timer=setTimeout(()=>reject(Error("seek timeout")),5000);v.addEventListener("seeked",()=>{clearTimeout(timer);resolve();},{once:true});v.currentTime=t;});await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));return {time:v.currentTime,duration:v.duration,decoded:v.getVideoPlaybackQuality().totalVideoFrames,ready:v.readyState,seekable:v.seekable.length?v.seekable.end(v.seekable.length-1):null};},{native:Boolean(e.captureDetails.nativeRawCompatibility||e.captureDetails.nativePresentationExtent),lastPts:lastFramePTS/1000});
   assert.ok(nearEnd.decoded>0&&nearEnd.ready>=2&&nearEnd.time>=((e.captureDetails.nativeRawCompatibility||e.captureDetails.nativePresentationExtent)?lastFramePTS/1000:nearEnd.duration-.12)&&nearEnd.seekable!==null,"Actual Chrome playback/near-end decode failed "+clip.file);
   if(e.captureDetails.recording.containerTimingCorrection||e.componentId.startsWith("glass-")||e.themeRecapture)await v.screenshot({path:new URL("vfr-final-"+e.framework+"-"+e.componentId+(e.themeRecapture?"-"+e.theme:"")+"-"+clip.format+".png",output).pathname});
   const result={framework:e.framework,id:e.componentId,theme:e.theme??null,freshThemeCapture:Boolean(e.themeRecapture),format:clip.format,sha256:clip.sha256,declaredDurationMs:clip.durationMs,lastDecodedPresentationTimestampMs:lastFramePTS,lastDecodedSampleExtentMs:(e.captureDetails.nativeRawCompatibility||e.captureDetails.nativePresentationExtent)?clip.durationMs:lastSampleEnd,browserDurationMs:Math.round(actual.duration*1000),nearEnd};
   results.push(result);console.log("PASS actual Chrome native "+clip.format,JSON.stringify(result));
  }
 }
 await writeFile(new URL("vfr-browser-results.json",output),JSON.stringify(results,null,2)+"\n");
}finally{await browser.close();}
