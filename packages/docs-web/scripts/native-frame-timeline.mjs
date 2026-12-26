// Compare actual decoded display timestamps; do not interpolate or manufacture frames.
import {execFileSync} from "node:child_process";
import assert from "node:assert/strict";
export function decodedPresentationTimeline(path){
 const probe=JSON.parse(execFileSync("ffprobe",["-v","error","-select_streams","v:0","-show_frames","-show_entries","frame=best_effort_timestamp_time,duration_time,pkt_duration_time","-of","json",path],{encoding:"utf8",maxBuffer:4*1024*1024}));
 const pts=probe.frames.map(f=>Math.round(Number(f.best_effort_timestamp_time)*1000000));
 assert.ok(pts.length>1&&pts.every((t,i)=>Number.isSafeInteger(t)&&(i===0||t>=pts[i-1])),"Invalid decoded frame presentation timestamps: "+path);
 const last=probe.frames.at(-1),sampleDuration=Math.round(Number(last.duration_time??last.pkt_duration_time??0)*1000000);
 assert.ok(Number.isSafeInteger(sampleDuration)&&sampleDuration>=0);
 return {pts,lastSampleDurationUs:sampleDuration};
}
export const decodedPresentationTimestamps=path=>decodedPresentationTimeline(path).pts;
export function compareDecodedTimeline(source,derived,maxAllowedDeltaUs=0){
 const a=decodedPresentationTimestamps(source),b=decodedPresentationTimestamps(derived);
 assert.equal(b.length,a.length,"Derived recording frame count changed");
 const maxTimestampDeltaUs=Math.max(...a.map((t,i)=>Math.abs(t-b[i])));
 assert.ok(maxTimestampDeltaUs<=maxAllowedDeltaUs,"Derived recording presentation timestamps changed beyond permitted container quantization: "+maxTimestampDeltaUs+"µs");
 return {frameCount:a.length,maxTimestampDeltaUs};
}
