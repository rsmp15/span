// Generate only from validated, actually supplied native recordings. Never synthesizes frames.
import {readFile,writeFile,rename,mkdtemp,rm} from "node:fs/promises";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import {fileURLToPath} from "node:url";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {verifyThumbnail} from "./native-thumbnail-format.mjs";
const root=new URL("../public/native-videos/",import.meta.url);
execFileSync(process.execPath,[fileURLToPath(new URL("./verify-native-videos.mjs",import.meta.url))],{stdio:"inherit"});
const manifest=JSON.parse(await readFile(new URL("manifest.json",root),"utf8"));
const temp=await mkdtemp(join(tmpdir(),"span-native-thumb-"));
const ff=(args)=>execFileSync("ffmpeg",["-hide_banner","-loglevel","error","-y",...args]);
try{
 for(const entry of [...manifest.videos,...(manifest.themeVideos??[])]){
  if(entry.thumbnail)continue;
  const input=fileURLToPath(new URL(entry.file,root));
  let output=null,posterOnly=null;
  for(const [maxW,maxH,fps,q] of [[320,560,8,68],[280,500,7,58],[240,420,6,49],[200,360,5,40]]){
    const filter="scale="+maxW+":"+maxH+":force_original_aspect_ratio=decrease:force_divisible_by=2";
    const animation=join(temp,"animation.webp"),poster=join(temp,"poster.webp"),gif=join(temp,"comparison.gif");
    const stem=entry.file.slice(0,-4);
    const seconds=Math.min(entry.durationMs/1000,8);
    ff(["-i",input,"-vf",filter,"-frames:v","1","-c:v","libwebp","-quality","72",poster]);
    // For longer actual interactions, never present a cut-off animation as the full response. Use the actual static poster and retain full native playback in details.
    if(entry.durationMs>8000){const pb=await readFile(poster);if(pb.length>120000)continue;const p=verifyThumbnail(pb,false);output={thumbnail:{poster:{file:stem+".poster.webp",width:p.width,height:p.height,bytes:pb.length,sha256:createHash("sha256").update(pb).digest("hex")},sourceSha256:entry.sha256},pb};console.log(stem+": full native interaction exceeds 8s; actual static poster, full original clip on detail");break;}
    ff(["-i",input,"-t",String(seconds),"-vf","fps="+fps+","+filter,"-an","-c:v","libwebp_anim","-quality",String(q),"-compression_level","5","-loop","0",animation]);
    ff(["-i",input,"-t",String(seconds),"-vf","fps="+fps+","+filter,"-an",gif]);
    const [ab,pb,gb]=await Promise.all([readFile(animation),readFile(poster),readFile(gif)]);
    if(pb.length>120000)continue;
    const metadata=(asset,suffix,info)=>({file:stem+suffix+".webp",width:info.width,height:info.height,bytes:asset.length,sha256:createHash("sha256").update(asset).digest("hex")});
    let a,p;try{p=verifyThumbnail(pb,false);}catch{continue;}
    if(!posterOnly)posterOnly={thumbnail:{poster:metadata(pb,".poster",p),sourceSha256:entry.sha256},pb};
    if(ab.length>400000)continue;
    try{a=verifyThumbnail(ab,true);}catch{continue;}
    if(a.durationMs<250||a.durationMs>10000)continue;
    output={thumbnail:{poster:metadata(pb,".poster",p),animation:metadata(ab,".animated",a),durationMs:a.durationMs,sourceSha256:entry.sha256},pb,ab};
    console.log(stem+": MP4 "+entry.bytes+" B; animated WebP "+ab.length+" B; poster "+pb.length+" B; GIF benchmark "+gb.length+" B");
    break;
  }
  if(!output&&posterOnly){output=posterOnly;console.log(entry.file+": still native poster only; no qualifying actual animation.");}
  if(!output){console.log(entry.file+": thumbnail could not meet size budget.");continue;}
  await writeFile(new URL(output.thumbnail.poster.file,root),output.pb);
  if(output.thumbnail.animation)await writeFile(new URL(output.thumbnail.animation.file,root),output.ab);
  entry.thumbnail=output.thumbnail;
 }
 await writeFile(new URL("manifest.json.next",root),JSON.stringify(manifest,null,2)+"\n");
 await rename(new URL("manifest.json.next",root),new URL("manifest.json",root));
}finally{await rm(temp,{recursive:true,force:true});}
execFileSync(process.execPath,[fileURLToPath(new URL("./verify-native-videos.mjs",import.meta.url))],{stdio:"inherit"});
