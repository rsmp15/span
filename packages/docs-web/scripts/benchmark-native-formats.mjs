// Genuine captured screen recordings only. This is a cloud-only benchmark.
import {readFile,writeFile,mkdtemp,rm,stat,rename,mkdir} from "node:fs/promises";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import {createServer} from "node:http";
import {fileURLToPath} from "node:url";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {chromium} from "@playwright/test";
const root=new URL("../public/native-videos/",import.meta.url);
execFileSync(process.execPath,[fileURLToPath(new URL("./verify-native-videos.mjs",import.meta.url))],{stdio:"inherit"});
const manifest=JSON.parse(await readFile(new URL("manifest.json",root),"utf8"));
const args=process.argv.slice(2),publish=args.includes("--qualify-webm");
const selected=manifest.videos.filter(e=>!args.some(a=>a.startsWith("--id="))||args.includes("--id="+e.componentId));
if(!selected.length){console.log("No genuine captures: format benchmark not run.");process.exit(0);}
const tmp=await mkdtemp(join(tmpdir(),"span-format-benchmark-"));
const report=[];
const ff=(a,verbose=false)=>execFileSync("ffmpeg",["-hide_banner","-y","-loglevel",verbose?"info":"error",...a],{encoding:"utf8",stdio:["ignore","pipe","pipe"]});
const probe=(path)=>JSON.parse(execFileSync("ffprobe",["-v","error","-show_streams","-show_format","-of","json",path],{encoding:"utf8"}));
function similarity(source,candidate){
 // FFmpeg emits SSIM on stderr. Compare same normalized timestamps/dimensions.
 const log=execFileSync("ffmpeg",["-hide_banner","-loglevel","info","-i",source,"-i",candidate,"-lavfi","[0:v]settb=AVTB,setpts=PTS-STARTPTS[a];[1:v]settb=AVTB,setpts=PTS-STARTPTS[b];[a][b]ssim=stats_file=-","-f","null","-"],{encoding:"utf8",stdio:["ignore","pipe","ignore"]});
 const values=[...log.matchAll(/All:([\d.]+)/g)].map(x=>Number(x[1]));return values.length?values.reduce((a,b)=>a+b,0)/values.length:null;
}
const mime={".gif":"image/gif",".webp":"image/webp",".webm":"video/webm",".mp4":"video/mp4"};
let files={};
const server=createServer(async(req,res)=>{
 try{
  if(req.url==="/"){res.setHeader("Content-Type","text/html");return res.end("<html><body></body></html>");}
  const name=new URL(req.url,"http://localhost").pathname.slice(1),path=files[name];
  if(!path){res.statusCode=404;res.end();return;}
  const buf=await readFile(path),range=req.headers.range?.match(/^bytes=(\d+)-(\d*)$/);
  res.setHeader("Cache-Control","no-store");res.setHeader("Content-Type",mime[name.slice(name.lastIndexOf("."))]);res.setHeader("Accept-Ranges","bytes");
  if(range){const start=Number(range[1]),end=range[2]?Math.min(Number(range[2]),buf.length-1):buf.length-1;if(start>=buf.length||end<start){res.statusCode=416;return res.end();}res.statusCode=206;res.setHeader("Content-Range","bytes "+start+"-"+end+"/"+buf.length);res.setHeader("Content-Length",end-start+1);res.end(buf.subarray(start,end+1));}
  else{res.setHeader("Content-Length",buf.length);res.end(buf);}
 }catch{res.statusCode=500;res.end();}
});
await new Promise(resolve=>server.listen(0,"127.0.0.1",resolve));
const url="http://127.0.0.1:"+server.address().port;
let browser;
try{
 const options={headless:true,args:["--no-sandbox","--disable-dev-shm-usage"]};
 try{browser=await chromium.launch({...options,channel:"chrome"});}catch{browser=await chromium.launch(options);}
 async function firstFrame(name){
  const timings=[];
  for(let sample=0;sample<3;sample++){
   const context=await browser.newContext();const page=await context.newPage();
   try{
    const cdp=await context.newCDPSession(page);
    await cdp.send("Network.enable");await cdp.send("Network.setCacheDisabled",{cacheDisabled:true});
    await cdp.send("Network.emulateNetworkConditions",{offline:false,latency:80,downloadThroughput:187500,uploadThroughput:93750,connectionType:"cellular3g"});
    await page.goto(url);
    const result=await page.evaluate(async(name)=>{
      const video=name.endsWith(".mp4")||name.endsWith(".webm");
      const start=performance.now();
      const el=video?document.createElement("video"):document.createElement("img");
      document.body.append(el);
      if(video){el.muted=true;el.preload="auto";el.playsInline=true;}
      const supported=!video||Boolean(el.canPlayType(name.endsWith(".webm")?'video/webm; codecs="vp9"':'video/mp4; codecs="avc1.42E01E"'));
      if(!supported)return {supported:false};
      return await new Promise(resolve=>{
       const timer=setTimeout(()=>resolve({supported:true,timeout:true}),20000);
       const finish=(result)=>{clearTimeout(timer);resolve(result);};
       // First decoded video frame versus decoded image (image decoding may await more data).
       el.addEventListener(video?"loadeddata":"load",async()=>{if(!video)await el.decode().catch(()=>{});finish({supported:true,ms:Math.round(performance.now()-start)});},{once:true});
       el.addEventListener("error",()=>finish({supported:true,error:true}),{once:true});
       el.src="/"+name+"?sample="+Math.random();
      });
    },name);
    timings.push(result);
   }finally{await context.close();}
  }
  const values=timings.flatMap(t=>typeof t.ms==="number"?[t.ms]:[]).sort((a,b)=>a-b);
  return {samples:timings,medianMs:values.length===3?values[1]:null};
 }
 for(const entry of selected){
   const stem=entry.framework+"-"+entry.componentId,source=fileURLToPath(new URL(entry.file,root));
   const master=join(tmp,stem+".mkv"),duration=Math.min(8,entry.durationMs/1000);
   // Exact same lossless source frames for all four formats: no fabricated test media.
   ff(["-i",source,"-t",String(duration),"-vf","fps=8,scale=320:560:force_original_aspect_ratio=decrease:force_divisible_by=2,format=yuv420p","-an","-c:v","ffv1",master]);
   const outputs={ "sample.mp4":join(tmp,stem+".mp4"),"sample.webm":join(tmp,stem+".webm"),"sample.webp":join(tmp,stem+".webp"),"sample.gif":join(tmp,stem+".gif")};
   ff(["-i",master,"-c:v","libx264","-preset","medium","-crf","23","-movflags","+faststart",outputs["sample.mp4"]]);
   ff(["-i",master,"-c:v","libvpx-vp9","-crf","30","-b:v","0","-deadline","good","-cpu-used","2","-row-mt","1",outputs["sample.webm"]]);
   ff(["-i",master,"-c:v","libwebp_anim","-quality","68","-compression_level","5","-loop","0",outputs["sample.webp"]]);
   ff(["-i",master,"-filter_complex","[0:v]split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=3","-loop","0",outputs["sample.gif"]]);
   files=outputs;
   const result={framework:entry.framework,componentId:entry.componentId,sourceSha256:entry.sha256,resolution:probe(master).streams[0].width+"x"+probe(master).streams[0].height,fps:8,durationSeconds:duration,network:{rttMs:80,downKbps:1500,upKbps:750,coldCache:true},formats:{}};
   for(const [name,path] of Object.entries(outputs)){
    const size=(await stat(path)).size;
    let ssim=null;
    if(!name.endsWith(".webp"))try{ssim=similarity(master,path);}catch{}
    result.formats[name]={bytes:size,ssim,firstFrame:await firstFrame(name)};
   }
   // Full-resolution, full-duration detail alternative. Keep only if strong quality and bytes gain;
   // Chrome must actually decode it. MP4 remains canonical and fallback for other browsers.
   if(publish&&!entry.webm){
    const path=join(tmp,stem+"-full.webm");
    ff(["-i",source,"-an","-c:v","libvpx-vp9","-crf","28","-b:v","0","-deadline","good","-cpu-used","2","-row-mt","1","-pix_fmt","yuv420p",path]);
    const bytes=(await stat(path)).size,ssim=similarity(source,path),probed=probe(path),dur=Math.round(Number(probed.format.duration)*1000);
    files={"full.webm":path};const decode=await firstFrame("full.webm");
    result.detailCandidate={bytes,originalMp4Bytes:entry.bytes,ssim,durationMs:dur,firstFrame:decode,qualified:false};
    if(bytes>=1024&&bytes<=entry.bytes*.85&&ssim!==null&&ssim>=.97&&decode.medianMs!==null&&Math.abs(dur-entry.durationMs)<=Math.max(150,entry.durationMs*.02)&&probed.streams[0].width===entry.width&&probed.streams[0].height===entry.height){
      const buffer=await readFile(path),file=entry.framework+"/"+entry.componentId+".webm";
      await writeFile(new URL(file,root),buffer);
      entry.webm={file,codec:"vp9",width:entry.width,height:entry.height,durationMs:dur,bytes,sha256:createHash("sha256").update(buffer).digest("hex"),sourceSha256:entry.sha256,ssim,purpose:"smaller"};result.detailCandidate.qualified=true;
    }
   }
   report.push(result);console.log(JSON.stringify(result));
 }
 if(publish){await writeFile(new URL("manifest.json.next",root),JSON.stringify(manifest,null,2)+"\n");await rename(new URL("manifest.json.next",root),new URL("manifest.json",root));}
 const evidence=new URL("../test-output/",import.meta.url);await mkdir(evidence,{recursive:true});await writeFile(new URL("native-format-benchmark.json",evidence),JSON.stringify(report,null,2)+"\n");
}finally{if(browser)await browser.close();await new Promise(resolve=>server.close(resolve));await rm(tmp,{recursive:true,force:true});}
execFileSync(process.execPath,[fileURLToPath(new URL("./verify-native-videos.mjs",import.meta.url))],{stdio:"inherit"});
