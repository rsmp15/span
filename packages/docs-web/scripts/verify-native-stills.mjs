// Validate every genuine native still by exact file bytes, component source and run.
import {readFile,readdir} from "node:fs/promises";
import {createHash} from "node:crypto";
import assert from "node:assert/strict";
const root=new URL("../public/native-stills/",import.meta.url);
const data=JSON.parse(await readFile(new URL("../src/native-stills.json",import.meta.url),"utf8"));
const snippets=JSON.parse(await readFile(new URL("../src/snippets.json",import.meta.url),"utf8"));
const nativeManifest=JSON.parse(await readFile(new URL("../public/native-videos/manifest.json",import.meta.url),"utf8"));
assert.equal(data.schemaVersion,1);
const seen=new Set(),thumbSeen=new Set();
import {verifyThumbnail} from './native-thumbnail-format.mjs';
for(const s of data.stills){
 assert.match(s.componentId,/^[a-z0-9]+(?:-[a-z0-9]+)*$/);
 assert.ok(["flutter","swiftui","kotlin"].includes(s.framework));
 const key=s.framework==="swiftui"?"swift":s.framework,ex=snippets[s.componentId]?.[key];
 assert.ok(ex?.verification,"Still must have verified source");
 assert.ok(ex.source.includes("/blob/"+s.sourceCommit+"/"));
 const clip=nativeManifest.videos.find(v=>v.componentId===s.componentId&&v.framework===s.framework&&v.sourceCommit===s.sourceCommit&&v.sourceRun===s.sourceRun);
 if(ex.verification.run!==s.sourceRun)assert.equal(clip?.captureDetails?.afterSha256,s.sha256,"Still must be bound to exact verified capture after-frame");
 if(clip?.captureDetails)assert.equal(clip.captureDetails.afterSha256,s.sha256,"Still differs from approved capture after-frame");
 assert.match(s.sourceCommit,/^[a-f0-9]{40}$/);
 assert.match(s.sha256,/^[a-f0-9]{64}$/);
 assert.match(s.artifactSha256,/^[a-f0-9]{64}$/);
 assert.ok(Number.isSafeInteger(s.artifactId));
 if(s.apkSourceRun!==undefined){assert.match(s.apkSourceRun,/^\d+$/);assert.match(s.apkSha256,/^[a-f0-9]{64}$/);assert.match(s.captureHarnessCommit,/^[a-f0-9]{40}$/);assert.ok(typeof s.assertedBefore==="string"&&s.assertedBefore.length>4&&typeof s.assertedAfter==="string"&&s.assertedAfter.length>4);}

 if(s.artifactUrl!==undefined){assert.match(s.artifactUrl,/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/artifacts\/\d+$/);assert.ok(s.artifactUrl.endsWith('/'+s.artifactId));}
 assert.ok(s.device&&["android","ios"].includes(s.device.platform)&&typeof s.device.name==="string"&&typeof s.device.simulator==="boolean");
 assert.ok(s.framework!=="swiftui"||s.device.platform==="ios");
 assert.ok(s.framework!=="kotlin"||s.device.platform==="android");
 assert.ok(typeof s.caption==="string"&&s.caption.trim().length>5);
 assert.equal(s.file,s.framework+"/"+s.componentId+".png");
 assert.ok(!seen.has(s.file));seen.add(s.file);
 const bytes=await readFile(new URL(s.file,root));
 assert.equal(bytes.length,s.bytes);
 assert.equal(createHash("sha256").update(bytes).digest("hex"),s.sha256);
 assert.equal(bytes.subarray(0,8).toString("hex"),"89504e470d0a1a0a");
 assert.equal(bytes.readUInt32BE(16),s.width);assert.equal(bytes.readUInt32BE(20),s.height);
 if(s.thumbnail){const t=s.thumbnail;assert.equal(t.file,s.framework+"/"+s.componentId+".thumb.webp");assert.equal(t.sourceSha256,s.sha256);assert.match(t.sha256,/^[a-f0-9]{64}$/);assert.ok(Number.isSafeInteger(t.bytes)&&t.bytes>0&&t.bytes<=30000&&t.bytes<s.bytes&&Number.isFinite(t.ssim)&&t.ssim>=.97&&t.ssim<=1);const data=await readFile(new URL(t.file,root));assert.equal(data.length,t.bytes);assert.equal(createHash("sha256").update(data).digest("hex"),t.sha256);const geometry=verifyThumbnail(data,false);assert.equal(geometry.width,t.width);assert.equal(geometry.height,t.height);assert.equal(t.width,220);assert.ok(t.height>=64&&t.height<=560);assert.ok(!thumbSeen.has(t.file));thumbSeen.add(t.file);}
 console.log("PASS actual native still:",s.framework,s.componentId,s.sourceCommit);
}
for(const f of ["flutter","swiftui","kotlin"]){
 const dir=new URL(f+"/",root);
 let files=[];try{files=await readdir(dir);}catch(e){if(e.code!=="ENOENT")throw e;}
 for(const file of files.filter(n=>n.endsWith(".png")))assert.ok(seen.has(f+"/"+file),"Unregistered still "+f+"/"+file);
 for(const file of files.filter(n=>n.endsWith(".webp")))assert.ok(thumbSeen.has(f+"/"+file),"Unregistered derived still thumbnail "+f+"/"+file);
}
console.log("Verified "+seen.size+" genuine still screenshots and "+thumbSeen.size+" checksum-bound static gallery WebP derivatives; no native motion implied.");
