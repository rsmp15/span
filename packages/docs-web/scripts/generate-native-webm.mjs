// Native VP9 compatibility alternative derived from each exact verified native MP4.
// Preserve full duration, dimensions and frames. Qualify SSIM >= .97. MP4 stays canonical.
import {readFile,writeFile,rename,mkdtemp,rm,stat} from "node:fs/promises";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import {fileURLToPath} from "node:url";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {compareDecodedTimeline} from "./native-frame-timeline.mjs";
const root=new URL("../public/native-videos/",import.meta.url);
const check=()=>execFileSync(process.execPath,[fileURLToPath(new URL("./verify-native-videos.mjs",import.meta.url))],{stdio:"inherit"});
check();
const manifest=JSON.parse(await readFile(new URL("manifest.json",root),"utf8"));
const temp=await mkdtemp(join(tmpdir(),"span-native-vp9-"));
try{
 for(const entry of [...manifest.videos,...(manifest.themeVideos??[])]){
  if(entry.webm)continue;
  if(entry.themeRecapture)throw Error('Fresh theme recordings require independently prequalified exact source WebM and native presentation extent');
  const input=fileURLToPath(new URL(entry.file,root)),output=join(temp,"video.webm");
  let qualified=false;
  const timedVfr=["kotlin","flutter"].includes(entry.framework)&&Boolean(entry.captureDetails);
  const maxDeltaUs=entry.framework==="kotlin"?0:500;
  for(const crf of [28,32,36,40,24,20,16]){
   execFileSync("ffmpeg",["-hide_banner","-loglevel","error","-y","-i",input,"-an",...(timedVfr?["-fps_mode","passthrough","-enc_time_base","1:1000"]:[]),"-c:v","libvpx-vp9","-crf",String(crf),"-b:v","0","-deadline","good","-cpu-used","2","-row-mt","1","-pix_fmt","yuv420p",output]);
   const log=execFileSync("ffmpeg",["-hide_banner","-loglevel","info","-i",input,"-i",output,"-lavfi","[0:v]settb=AVTB,setpts=PTS-STARTPTS[a];[1:v]settb=AVTB,setpts=PTS-STARTPTS[b];[a][b]ssim=stats_file=-","-f","null","-"],{encoding:"utf8",stdio:["ignore","pipe","ignore"]});
   const vals=[...log.matchAll(/All:([\d.]+)/g)].map(x=>Number(x[1]));
   const ssim=vals.length?vals.reduce((a,b)=>a+b,0)/vals.length:0;
   const bytes=(await stat(output)).size,probe=JSON.parse(execFileSync("ffprobe",["-v","error","-show_streams","-show_format","-of","json",output],{encoding:"utf8"}));
   const stream=probe.streams.find(s=>s.codec_type==="video"),durationMs=Math.round(Number(probe.format.duration)*1000);
   if(ssim<.97)continue;
   if(bytes<1024||bytes>Math.min(25000000,Math.max(25000,entry.bytes*2))||stream?.width!==entry.width||stream?.height!==entry.height||Math.abs(durationMs-entry.durationMs)>Math.max(150,entry.durationMs*.02))continue;
   const timelineVerification=timedVfr?compareDecodedTimeline(input,output,maxDeltaUs):undefined;
   const purpose=bytes<=entry.bytes*.85?"smaller":"compatibility";
   const data=await readFile(output),file=entry.framework+"/"+entry.componentId+".webm";
   await writeFile(new URL(file,root),data);
   entry.webm={file,codec:"vp9",purpose,width:entry.width,height:entry.height,durationMs,bytes,sha256:createHash("sha256").update(data).digest("hex"),sourceSha256:entry.sha256,ssim,...(timelineVerification?{timelineVerification}:{})};
   console.log(entry.file+" -> "+file+" "+bytes+" B vs "+entry.bytes+" B, SSIM "+ssim.toFixed(6)+" ("+purpose+")");
   qualified=true;break;
  }
  if(!qualified)throw Error("No validated native VP9 compatibility encode: "+entry.file);
 }
 await writeFile(new URL("manifest.json.next",root),JSON.stringify(manifest,null,2)+"\n");
 await rename(new URL("manifest.json.next",root),new URL("manifest.json",root));
}finally{await rm(temp,{recursive:true,force:true});}
check();
