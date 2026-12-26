// Derive a tiny static gallery image from each exact verified original native still.
// Original PNG stays canonical for detail/download; no animation or generated content.
import {readFile,writeFile,mkdtemp,rm,stat} from "node:fs/promises";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import {fileURLToPath} from "node:url";
import {tmpdir} from "node:os";
import {join} from "node:path";
import assert from "node:assert/strict";
import {verifyThumbnail} from "./native-thumbnail-format.mjs";
const root=new URL("../public/native-stills/",import.meta.url),source=new URL("../src/native-stills.json",import.meta.url);
const manifest=JSON.parse(await readFile(source,"utf8"));
const digest=bytes=>createHash("sha256").update(bytes).digest("hex");
const temp=await mkdtemp(join(tmpdir(),"span-still-thumb-"));
let originalBytes=0,thumbnailBytes=0,generated=0;
try{
 for(const still of manifest.stills){
  const original=new URL(still.file,root),bytes=await readFile(original);
  assert.equal(bytes.length,still.bytes);assert.equal(digest(bytes),still.sha256);
  originalBytes+=bytes.length;
  if(still.thumbnail){thumbnailBytes+=still.thumbnail.bytes;continue;}
  const input=fileURLToPath(original),output=join(temp,"still.webp"),file=still.framework+"/"+still.componentId+".thumb.webp";
  for(const quality of [85,80,75,70]){
   execFileSync("ffmpeg",["-hide_banner","-loglevel","error","-y","-i",input,"-vf","scale=220:-2:flags=lanczos","-frames:v","1","-c:v","libwebp","-quality",String(quality),output]);
   const derived=await readFile(output),size=(await stat(output)).size,geometry=verifyThumbnail(derived,false);
   assert.equal(geometry.width,220);assert.ok(geometry.height>=64&&geometry.height<=560);
   const log=execFileSync("ffmpeg",["-hide_banner","-loglevel","info","-i",input,"-i",output,"-lavfi","[0:v]scale=220:-2:flags=lanczos,format=yuv420p[a];[1:v]format=yuv420p[b];[a][b]ssim=stats_file=-","-frames:v","1","-f","null","-"],{encoding:"utf8",stdio:["ignore","pipe","ignore"]});
   const ssim=Number(log.match(/All:([\d.]+)/)?.[1]??0);
   if(size>30000||ssim<.97||size>=bytes.length)continue;
   await writeFile(new URL(file,root),derived);
   still.thumbnail={file,width:geometry.width,height:geometry.height,bytes:size,sha256:digest(derived),sourceSha256:still.sha256,ssim};
   generated++;thumbnailBytes+=size;
   console.log("Static actual still thumbnail",still.framework,still.componentId,bytes.length,"→",size,"bytes, scaled SSIM",ssim);
   break;
  }
  if(!still.thumbnail){thumbnailBytes+=bytes.length;console.log("No smaller qualified thumbnail; retain the actual original still gallery fallback",still.file);}
 }
 const raw=JSON.stringify(manifest,null,2)+"\n";
 await writeFile(source,raw);
 await writeFile(new URL("manifest.json",root),raw);
 const stats={originalBytes,galleryBytes:thumbnailBytes,stillCount:manifest.stills.length,optimizedCount:manifest.stills.filter(s=>s.thumbnail).length,generated};
 await writeFile(new URL("thumbnail-stats.json",root),JSON.stringify(stats,null,2)+"\n");
 console.log("Actual original vs gallery image byte totals",JSON.stringify(stats));
}finally{await rm(temp,{recursive:true,force:true});}
