import {chromium} from '@playwright/test';
import {readFile,writeFile} from 'node:fs/promises';
import {createServer} from 'node:http';
import assert from 'node:assert/strict';
import path from 'node:path';
const root='/tmp/flutter-fresh-additional-canonical';
const manifest=JSON.parse(await readFile(root+'/manifest.json','utf8'));
const s=createServer(async(req,res)=>{
 try {
  if(req.url==='/'){res.setHeader('Content-Type','text/html; charset=utf-8');res.end('<video muted preload="auto"></video><canvas></canvas>');return;}
  const f=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname);
  assert(f.startsWith(root+'/'));
  const b=await readFile(f);let ct=f.endsWith('.mp4')?'video/mp4':f.endsWith('.webm')?'video/webm':'image/png';
  res.setHeader('Content-Type',ct);res.setHeader('Accept-Ranges','bytes');
  const m=/^bytes=(\d+)-(\d*)$/.exec(req.headers.range??'');
  if(m){let a=Number(m[1]),z=m[2]?Math.min(b.length-1,Number(m[2])):b.length-1;if(a>=b.length){res.writeHead(416);res.end();return;}
   res.writeHead(206,{'Content-Range':'bytes '+a+'-'+z+'/'+b.length,'Content-Length':z-a+1});res.end(b.subarray(a,z+1));}
  else{res.writeHead(200,{'Content-Length':b.length});res.end(b);}
 }catch{res.writeHead(404);res.end();}
});
await new Promise(ok=>s.listen(0,'127.0.0.1',ok));
const browser=await chromium.launch({channel:'chrome',headless:true,args:['--no-sandbox','--autoplay-policy=no-user-gesture-required']});
const page=await browser.newPage();
const results=[];const errors=[];
try {
 await page.goto('http://127.0.0.1:'+s.address().port);await page.locator('canvas').waitFor();
 for(const row of manifest.themeVideos){
  for(const format of ['mp4','webm']){
   const result=await page.evaluate(async({id,format,durationMs,width,height,lastPtsMs,observedStateTimeMs})=>{
    const v=document.querySelector('video'),can=document.querySelector('canvas'),ctx=can.getContext('2d',{willReadFrequently:true});can.width=120;can.height=260;
    const event=(name,timeoutMs=15000)=>new Promise((ok,rej)=>{let timer=setTimeout(()=>{cleanup();rej(Error(name+' timeout; actual media duration='+v.duration+' currentTime='+v.currentTime))},timeoutMs);const on=()=>{cleanup();ok()},err=()=>{cleanup();rej(Error(v.error?.message||'video error'))},cleanup=()=>{clearTimeout(timer);v.removeEventListener(name,on);v.removeEventListener('error',err)};v.addEventListener(name,on,{once:true});v.addEventListener('error',err,{once:true});});
    v.pause();v.removeAttribute('src');v.load();
    let loaded=event('loadeddata');v.src='flutter/'+id+'.'+format;v.load();await loaded;
    const duration=v.duration;
    const compare=async(kind)=>{
     ctx.drawImage(v,0,0,120,260);const actualPng=can.toDataURL('image/png');const actual=ctx.getImageData(0,0,120,260).data;
     const im=new Image();im.src='evidence/'+id+'-decoded-'+kind+'.png';await im.decode();ctx.drawImage(im,0,0,120,260);
     const expected=ctx.getImageData(0,0,120,260).data;let sum=0;
     for(let i=0;i<actual.length;i++)if(i%4!==3)sum+=Math.abs(actual[i]-expected[i]);
     return {mae:sum/(120*260*3),actualPng};
    };
    await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))); // Actual loaded native frame must paint before the strict first-pixel comparison.
    const initial=await compare('first');
    let observedState=null,observedStateSeekMs=null;
    if(observedStateTimeMs!==null){const seeked=event('seeked');v.currentTime=observedStateTimeMs/1000;await seeked;if(v.readyState<2)await event('loadeddata');await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));observedState=await compare('observed-state');observedStateSeekMs=v.currentTime*1000;}
    // The true last native sample is available before its original measured end, not a synthetic freeze.
    const seeked=event('seeked');v.currentTime=(lastPtsMs+durationMs)/2000;await seeked;
    if(v.readyState<2)await event('loadeddata');
    const terminal=await compare('last');
    const at=v.currentTime;
    // Check genuine sequential playback of the full original source after the exact observed and final sample seeks.
    if(v.currentTime>.001){const zero=event('seeked');v.currentTime=0;await zero;}
    const playbackStart=v.currentTime;const ended=event('ended',Math.max(15000,Math.ceil(duration*1000)+8000));await v.play();await ended;
    const after=await compare('last');
    return {durationMs:duration*1000,initialMAE:initial.mae,terminalMAE:terminal.mae,endedMAE:after.mae,initialPng:initial.actualPng,terminalPng:terminal.actualPng,endedPng:after.actualPng,observedStateMAE:observedState?.mae??null,observedStatePng:observedState?.actualPng??null,observedStateSeekMs,playbackStartMs:playbackStart*1000,seekMs:at*1000,width:v.videoWidth,height:v.videoHeight,ended:v.ended,decoded:v.getVideoPlaybackQuality().totalVideoFrames};
   },{id:row.componentId+"."+row.theme,format,durationMs:row.durationMs,width:row.width,height:row.height,lastPtsMs:row.captureDetails.nativePresentationExtent.nativePtsTicks.at(-1)*1000/90000,observedStateTimeMs:row.themeRecapture.observedStateFrame?(()=>{const i=row.themeRecapture.observedStateFrame.frameIndex,p=row.captureDetails.nativePresentationExtent;return format==='webm'?p.webmPresentationPtsMs[i]+p.webmPresentationDurationMs[i]/2:(p.nativePtsTicks[i]+((p.nativePtsTicks[i+1]??p.nativeExtentTicks)-p.nativePtsTicks[i])/2)*1000/90000;})():null});
   for(const phase of ["initial","terminal","ended","observedState"]){if(result[phase+"Png"]!==null)await writeFile(root+"/evidence/"+row.componentId+"."+row.theme+"-"+format+"-chrome-"+phase+".png",Buffer.from(result[phase+"Png"].split(",")[1],"base64"));delete result[phase+"Png"];}
   if(!(Math.abs(result.durationMs-row.durationMs)<=2&&result.width===row.width&&result.height===row.height&&result.ended&&result.decoded>0&&result.playbackStartMs<=1&&result.initialMAE<8&&result.terminalMAE<8&&result.endedMAE<8&&(result.observedStateMAE===null||result.observedStateMAE<8)))errors.push({id:row.componentId,theme:row.theme,format,result});
   results.push({componentId:row.componentId,theme:row.theme,format,...result});console.log(row.componentId,format,'PASS',result);
  }
 }
 await writeFile(root+'/chrome-playback.json',JSON.stringify({browser:await browser.version(),results},null,2)+'\n');
 assert.deepEqual(errors,[],"Actual Chrome strict pixel/extent checks; inspect raw browser screenshots for any failure");
}finally{await browser.close();s.close();}
