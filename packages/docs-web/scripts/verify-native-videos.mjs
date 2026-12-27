// Validate only genuine, supplied recordings; an empty manifest is intentionally valid.
import {readFile,stat,readdir} from "node:fs/promises";
import {createHash} from "node:crypto";
import {execFileSync} from "node:child_process";
import assert from "node:assert/strict";
import {fileURLToPath} from "node:url";
const root=new URL("../public/native-videos/",import.meta.url);
const manifest=JSON.parse(await readFile(new URL("manifest.json",root),"utf8"));
const pins=JSON.parse(await readFile(new URL("../src/native-video-pins.json",import.meta.url),"utf8"));
const capturePins=JSON.parse(await readFile(new URL("../src/native-video-capture-pins.json",import.meta.url),"utf8"));
const componentPins=JSON.parse(await readFile(new URL("../src/native-video-component-pins.json",import.meta.url),"utf8"));
const snippets=JSON.parse(await readFile(new URL("../src/snippets.json",import.meta.url),"utf8"));
assert.equal(manifest.schemaVersion,1);
assert.ok(Array.isArray(manifest.videos)&&manifest.videos.length<=Object.values(snippets).reduce((n,examples)=>n+Object.keys(examples).length,0));
const seen=new Set(), seenThumbnails=new Set(),seenWebM=new Set(),seenRaw=new Set();
import {compareDecodedTimeline,decodedPresentationTimestamps} from "./native-frame-timeline.mjs";
import {verifyThumbnail} from './native-thumbnail-format.mjs';
const validText=(v,min,max)=>typeof v==="string"&&v.trim().length>=min&&v.length<=max;
const intIn=(v,min,max)=>Number.isInteger(v)&&v>=min&&v<=max;
async function verifyRawCompatibility(entry,proof){
 const {componentId,file,sha256,bytes,durationMs,width,height}=entry;
 assert.equal(entry.framework,"swiftui");
 assert.equal(proof.sourceFile,"raw/swiftui/"+componentId+".mov");
 assert.equal(proof.mp4Sha256,sha256);assert.equal(proof.mp4Bytes,bytes);assert.equal(proof.rawBytes,bytes);
 assert.equal(proof.width,width);assert.equal(proof.height,height);assert.equal(proof.sourceTimeBase,"1/600");assert.equal(proof.bFrames,1);
 assert.ok(proof.allEncodedPacketPayloadHashesAndPtsDtsEqual===true&&proof.allDecodedFramePixelHashesAndPtsEqual===true&&proof.sameSampleTableBytes===true);
 const [raw,mp4]=await Promise.all([readFile(new URL(proof.sourceFile,root)),readFile(new URL(file,root))]);
 assert.equal(raw.length,proof.rawBytes);assert.equal(createHash("sha256").update(raw).digest("hex"),proof.rawSha256);assert.equal(createHash("sha256").update(mp4).digest("hex"),sha256);
 const atoms=new Map();
 function scan(start,end){let at=start;while(at<end){const size=raw.readUInt32BE(at),name=raw.toString("ascii",at+4,at+8);assert.ok(size>=8&&at+size<=end);if(["moov","trak","mdia","minf","stbl","edts"].includes(name))scan(at+8,at+size);else atoms.set(name,at+8);at+=size;}assert.equal(at,end);}
 scan(0,raw.length);
 const field=(name,offset)=>raw.readUInt32BE(atoms.get(name)+offset);
 const table=name=>{const p=atoms.get(name),count=raw.readUInt32BE(p+4),rows=[];assert.ok(count>0&&count<=10000);for(let i=0;i<count;i++){const n=raw.readUInt32BE(p+8+i*8),v=raw.readInt32BE(p+12+i*8);assert.ok(n>0&&n<=10000&&rows.length+n<=10000);for(let j=0;j<n;j++)rows.push(v);}return rows;};
 assert.equal(field("mvhd",12),600);assert.equal(field("mdhd",12),600);
 const st=table("stts"),ct=table("ctts");assert.equal(st.length,ct.length);assert.ok(st.every(x=>x>0));let dts=0;
 const timestamps=st.map((dt,i)=>{const r={pts:dts+ct[i],duration:dt};dts+=dt;return r;}).sort((a,b)=>a.pts-b.pts);
 assert.deepEqual(timestamps.map(x=>x.pts),proof.nativePtsTicks);assert.equal(timestamps.length,proof.frameCount);assert.ok(timestamps.every((x,i)=>i===0?x.pts===0:x.pts>timestamps[i-1].pts));
 assert.equal(timestamps.at(-1).duration,proof.nativeFinalSampleDurationTicks);assert.equal(timestamps.at(-1).pts+timestamps.at(-1).duration,dts);
 assert.equal(dts,proof.nativeMediaTicks);assert.equal(field("mdhd",16),dts);assert.equal(Math.round(dts*1000/600),durationMs);
 assert.equal(field("mvhd",16),proof.originalMovieTicks);assert.equal(field("tkhd",20),proof.originalMovieTicks);assert.equal(field("elst",8),proof.originalMovieTicks);assert.ok(dts<proof.originalMovieTicks);
 const rebuilt=Buffer.from(raw);assert.equal(raw.subarray(0,20).toString("hex"),"0000001466747970717420200000000071742020");rebuilt.write("isom",8);rebuilt.write("isom",16);
 assert.deepEqual(proof.containerEdits[0],{field:"ftyp major/compatible brand",from:"qt  ",to:"isom",offsets:[8,16]});
 for(const [i,[name,offset]] of [["mvhd",16],["tkhd",20],["elst",8]].entries()){
  const pos=atoms.get(name)+offset,edit=proof.containerEdits[i+1];assert.deepEqual(edit,{field:name+" duration",offset:pos,fromTicks:proof.originalMovieTicks,toTicks:dts});rebuilt.writeUInt32BE(dts,pos);
 }
 assert.equal(proof.containerEdits.length,4);assert.ok(mp4.equals(rebuilt),"Native source sample bytes changed beyond expressly reviewed metadata edits");
 const rawPts=decodedPresentationTimestamps(fileURLToPath(new URL(proof.sourceFile,root))),mp4Pts=decodedPresentationTimestamps(fileURLToPath(new URL(file,root)));
 assert.deepEqual(rawPts,mp4Pts);assert.equal(mp4Pts.length,proof.frameCount);
 assert.ok(mp4Pts.every((t,i)=>Math.abs(t-Math.round(proof.nativePtsTicks[i]*1000000/600))<=1));
 const rounded=[...proof.nativePtsTicks.map(t=>Math.round(t*1000/600)),Math.round(dts*1000/600)];
 assert.deepEqual(proof.webmPresentationPtsMs,rounded.slice(0,-1));assert.deepEqual(proof.webmPresentationDurationMs,rounded.slice(1).map((t,i)=>t-rounded[i]));
 const w=entry.webm;assert.ok(w&&w.timelineVerification);
 const packets=JSON.parse(execFileSync("ffprobe",["-v","error","-select_streams","v:0","-show_packets","-show_entries","packet=pts,duration","-of","json",fileURLToPath(new URL(w.file,root))],{encoding:"utf8"})).packets;
 assert.deepEqual(packets.map(x=>Number(x.pts)),proof.webmPresentationPtsMs);assert.deepEqual(packets.map(x=>Number(x.duration)),proof.webmPresentationDurationMs);
 seenRaw.add(proof.sourceFile);
}
for(const entry of manifest.videos){
  const {componentId,framework,file,sourceCommit,sourceRun,device,interaction,durationMs,width,height,bytes,sha256,capturedAt,theme}=entry;
  assert.ok(Object.hasOwn(snippets,componentId), "Unknown component");
  assert.ok(Object.hasOwn(pins,framework), "Unknown framework");
  assert.ok(snippets[componentId][framework==="swiftui"?"swift":framework],"Recording has no source-backed framework example");
  const canonical=framework+"/"+componentId+".mp4";
  assert.equal(file,canonical);
  assert.ok(!seen.has(canonical), "Duplicate recording");
  seen.add(canonical);
  const base=componentPins[componentId]?.[framework]??pins[framework],captures=capturePins[framework]??[];
  assert.ok(sourceCommit===base||captures.some(capture=>sourceCommit===capture.captureCommit&&entry.implementationCommit===base&&capture.implementationCommit===base&&sourceRun===capture.sourceRun),"Recording is not from the verified native implementation or approved unchanged capture revision");
  if(entry.implementationCommit!==undefined)assert.equal(entry.implementationCommit,base);
  if(entry.captureNote!==undefined)assert.ok(validText(entry.captureNote,4,300));
  if(entry.captureDetails){
    const d=entry.captureDetails,r=d.recording;
    assert.ok(validText(d.assertedBefore,1,400)&&validText(d.assertedAfter,1,400)&&d.assertedBefore!==d.assertedAfter);
    assert.match(d.beforeSha256,/^[a-f0-9]{64}$/);assert.match(d.afterSha256,/^[a-f0-9]{64}$/);assert.match(d.artifactSha256,/^[a-f0-9]{64}$/);
    assert.ok(Number.isSafeInteger(d.artifactId)&&d.artifactId>0);
    if(d.apkSourceRun!==undefined){assert.match(d.apkSourceRun,/^\d+$/);assert.match(d.apkSha256,/^[a-f0-9]{64}$/);assert.match(d.captureHarnessCommit,/^[a-f0-9]{40}$/);}
    if(d.sourceBuildRun!==undefined){assert.match(d.sourceBuildRun,/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/);assert.match(d.sourceBuildArtifact,/^\d+$/);assert.match(d.sourceApkSha256,/^[a-f0-9]{64}$/);assert.match(d.captureHarnessCommit,/^[a-f0-9]{40}$/);}
    if(d.originalArtifactId!==undefined){assert.ok(Number.isSafeInteger(d.originalArtifactId)&&d.originalArtifactId>0);assert.match(d.originalArtifactSha256,/^[a-f0-9]{64}$/);assert.match(d.originalArtifactUrl,/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/artifacts\/\d+$/);}
    if(d.artifactUrl)assert.match(d.artifactUrl,/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/artifacts\/\d+$/);
    assert.ok(r&&validText(r.method,4,300)&&intIn(r.nativeSourceDurationMs,1,60000)&&r.normalizedDurationMs===durationMs&&r.timelineScale===1&&intIn(r.finalFrameHoldMs,0,60000)&&intIn(r.distinctDecodedFrames,2,10000));
    if(r.containerTimingCorrection){const c=r.containerTimingCorrection;assert.ok(d.originalArtifactId&&d.containerCorrectionRun);assert.match(d.containerCorrectionRun,/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/);assert.match(c.originalSha256,/^[a-f0-9]{64}$/);assert.equal(c.newSha256,sha256);assert.ok(c.originalSha256!==sha256&&intIn(c.originalDurationMs,500,60000)&&c.correctedDurationMs===durationMs&&validText(c.method,4,300)&&c.allEncodedPacketPayloadHashesAndPtsDtsEqual===true&&c.allDecodedFramePixelHashesAndPtsEqual===true&&intIn(c.frameCount,2,10000)&&intIn(c.oldFinalDecodeSampleDeltaMs,1,60000)&&intIn(c.newFinalDecodeSampleDeltaMs,1,60000)&&typeof c.sttsRowSplit==="boolean");}
    if(r.originalPresentationFrameCount!==undefined){assert.ok(intIn(r.originalPresentationFrameCount,2,10000)&&(d.nativeRawCompatibility?r.encodedBFrames===1:r.encodedBFrames===0)&&Number.isFinite(r.maxOriginalPresentationPtsErrorMs)&&r.maxOriginalPresentationPtsErrorMs>=0&&r.maxOriginalPresentationPtsErrorMs<=.5&&(r.maxSampleTimestampErrorMs===null||(Number.isFinite(r.maxSampleTimestampErrorMs)&&r.maxSampleTimestampErrorMs>=0&&r.maxSampleTimestampErrorMs<=.5)));}
    if(r.sampleElapsedMs!==undefined){assert.ok(Array.isArray(r.sampleElapsedMs)&&r.sampleElapsedMs.length===r.sampleCount&&r.sampleElapsedMs.every((v,i,a)=>Number.isFinite(v)&&v>=0&&(i===0||v>=a[i-1])));}
    if(d.gestureSequenceBoundsPx!==undefined)assert.ok(Array.isArray(d.gestureSequenceBoundsPx)&&d.gestureSequenceBoundsPx.length>=2&&d.gestureSequenceBoundsPx.length<=20);
    for(const bounds of [d.gestureBoundsPx,d.secondaryGestureBoundsPx,...(d.gestureSequenceBoundsPx??[])])if(bounds){assert.ok(Array.isArray(bounds)&&bounds.length===4&&bounds.every(Number.isFinite));const [x1,y1,x2,y2]=bounds;assert.ok(x1>=0&&y1>=0&&x1<x2&&y1<y2&&x2<=width&&y2<=height);}
    if(d.gesturePathDevicePx!==undefined){const path=d.gesturePathDevicePx,size=d.gestureDeviceSizePx;assert.ok(Array.isArray(path)&&path.length===4&&path.every(Number.isFinite)&&Array.isArray(size)&&size.length===2&&size.every(x=>Number.isInteger(x)&&x>0)&&path[0]>=0&&path[2]>=0&&path[0]<=size[0]&&path[2]<=size[0]&&path[1]>=0&&path[3]>=0&&path[1]<=size[1]&&path[3]<=size[1]);}
    if(d.gestureDispatchSecondsAfterHostRecordStart!==undefined)assert.ok(Number.isFinite(d.gestureDispatchSecondsAfterHostRecordStart)&&d.gestureDispatchSecondsAfterHostRecordStart>=0);
  }
  assert.match(sourceRun,/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/[0-9]+$/);
  assert.ok(device&&["ios","android"].includes(device.platform)&&validText(device.name,1,100)&&validText(device.osVersion,1,40)&&typeof device.simulator==="boolean");
  assert.ok(framework!=="swiftui"||device.platform==="ios");
  assert.ok(framework!=="kotlin"||device.platform==="android");
  assert.ok(validText(interaction,4,400));
  assert.ok(intIn(durationMs,500,60000)&&intIn(width,240,2160)&&intIn(height,240,3840));
  assert.ok(intIn(bytes,1024,25000000));
  assert.match(sha256,/^[a-f0-9]{64}$/);
  if(capturedAt!==undefined)assert.ok(typeof capturedAt==="string"&&!Number.isNaN(Date.parse(capturedAt)));
  if(theme!==undefined)assert.ok(["light","dark"].includes(theme));
  const target=new URL(file,root);
  assert.equal((await stat(target)).size,bytes,"Byte count mismatch for "+file);
  assert.equal(createHash("sha256").update(await readFile(target)).digest("hex"),sha256,"SHA-256 mismatch for "+file);
  const probe=JSON.parse(execFileSync("ffprobe",["-v","error","-show_streams","-show_format","-of","json",fileURLToPath(target)],{encoding:"utf8"}));
  const video=probe.streams.find(stream=>stream.codec_type==="video");
  assert.ok(video,"No real video stream for "+file);
  assert.equal(video.codec_name,"h264","Browser-compatible H.264 MP4 required: "+file);
  assert.equal(video.width,width);
  assert.equal(video.height,height);
  const originalFrames=entry.captureDetails?.recording?.originalPresentationFrameCount;
  if(originalFrames!==undefined){assert.equal(video.has_b_frames,entry.captureDetails?.nativeRawCompatibility?1:0,"H264 frame ordering must match the approved exact source");assert.equal(decodedPresentationTimestamps(fileURLToPath(target)).length,originalFrames,"Actual encoded frame count changed");}
  if(entry.captureDetails?.nativeRawCompatibility){assert.ok(Math.abs(Number(probe.format.duration)*1000-durationMs)<=1);await verifyRawCompatibility(entry,entry.captureDetails.nativeRawCompatibility);}
  else assert.ok(Math.abs(Number(probe.format.duration)*1000-durationMs)<=Math.max(150,durationMs*.02),"Duration mismatch for "+file);
  if(entry.webm){
    const w=entry.webm,expected=framework+"/"+componentId+".webm";
    assert.equal(w.file,expected);
    assert.equal(w.codec,"vp9");
    assert.equal(w.sourceSha256,sha256);
    assert.ok(["smaller","compatibility"].includes(w.purpose));
    assert.ok(intIn(w.bytes,1024,w.purpose==="smaller"?Math.floor(bytes*.85):Math.min(25000000,Math.max(25000,bytes*2)))&&Number.isFinite(w.ssim)&&w.ssim>=.97&&w.ssim<=1);
    assert.equal(w.width,width);assert.equal(w.height,height);
    assert.ok(intIn(w.durationMs,500,60000)&&Math.abs(w.durationMs-durationMs)<=Math.max(150,durationMs*.02));
    assert.match(w.sha256,/^[a-f0-9]{64}$/);
    const target=new URL(expected,root),buffer=await readFile(target);
    assert.equal(buffer.length,w.bytes);
    assert.equal(createHash("sha256").update(buffer).digest("hex"),w.sha256);
    const result=JSON.parse(execFileSync("ffprobe",["-v","error","-show_streams","-show_format","-of","json",fileURLToPath(target)],{encoding:"utf8"}));
    const stream=result.streams.find(stream=>stream.codec_type==="video");
    assert.equal(stream?.codec_name,"vp9");assert.equal(stream.width,width);assert.equal(stream.height,height);
    assert.ok(Math.abs(Number(result.format.duration)*1000-w.durationMs)<=(entry.captureDetails?.nativeRawCompatibility?1:Math.max(150,w.durationMs*.02)));
    if((['kotlin','flutter'].includes(framework)&&entry.captureDetails)||entry.captureDetails?.nativeRawCompatibility){
      const limit=framework==="kotlin"?0:500;
      assert.ok(w.timelineVerification&&intIn(w.timelineVerification.frameCount,2,10000)&&intIn(w.timelineVerification.maxTimestampDeltaUs,0,limit),"Missing VFR timeline evidence");
      assert.deepEqual(compareDecodedTimeline(fileURLToPath(new URL(file,root)),fileURLToPath(target),limit),w.timelineVerification,"Derived presentation timestamps changed");
    }
    assert.ok(!seenWebM.has(expected));seenWebM.add(expected);
  }
  if(entry.thumbnail){
    const t=entry.thumbnail;
    assert.equal(t.sourceSha256,sha256,"Thumbnail source hash does not match recording");
    const assets=[["poster",t.poster,120000]];
    if(t.animation)assets.push(["animated",t.animation,400000]);else assert.equal(t.durationMs,undefined);
    for(const [kind,asset,limit] of assets){
      const expected=framework+"/"+componentId+"."+kind+".webp";
      assert.equal(asset.file,expected);
      assert.ok(!seenThumbnails.has(expected));
      seenThumbnails.add(expected);
      const buffer=await readFile(new URL(expected,root));
      assert.ok(intIn(asset.bytes,100,limit));
      assert.equal(buffer.length,asset.bytes);
      assert.equal(createHash("sha256").update(buffer).digest("hex"),asset.sha256);
      const decoded=verifyThumbnail(buffer,kind==="animated");
      assert.equal(decoded.width,asset.width);
      assert.equal(decoded.height,asset.height);
      assert.ok(intIn(asset.width,64,320)&&intIn(asset.height,64,560));
      if(kind==="animated")assert.ok(intIn(t.durationMs,250,10000)&&Math.abs(t.durationMs-decoded.durationMs)<=1);
    }
    if(t.animation){assert.equal(t.poster.width,t.animation.width);assert.equal(t.poster.height,t.animation.height);}
  }
  console.log("Verified real native recording:",framework,componentId,device.name,sourceCommit);
}
// Reject unregistered MP4s, so a captured clip cannot accidentally appear under another framework.
for(const framework of Object.keys(pins)){
  let files=[]; try{files=await readdir(new URL(framework+"/",root));}catch(e){if(e.code!=="ENOENT")throw e;}
  for(const file of files.filter(file=>file.toLowerCase().endsWith(".mp4"))) assert.ok(seen.has(framework+"/"+file),"Unregistered video: "+framework+"/"+file);
  for(const file of files.filter(file=>file.toLowerCase().endsWith(".webm"))) assert.ok(seenWebM.has(framework+"/"+file),"Unregistered WebM: "+framework+"/"+file);
  for(const file of files.filter(file=>file.toLowerCase().endsWith(".webp"))) assert.ok(seenThumbnails.has(framework+"/"+file),"Unregistered thumbnail: "+framework+"/"+file);
}
let rawFiles=[];try{rawFiles=await readdir(new URL("raw/swiftui/",root));}catch(e){if(e.code!=="ENOENT")throw e;}
for(const name of rawFiles)assert.ok(seenRaw.has("raw/swiftui/"+name),"Unregistered original native MOV");
console.log("PASS: "+seen.size+" verified native video entries; "+seenThumbnails.size+" validated thumbnail assets; "+seenWebM.size+" qualified WebM alternatives; absent recordings remain unavailable.");
