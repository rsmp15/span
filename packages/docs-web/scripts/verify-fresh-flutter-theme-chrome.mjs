import {chromium} from '@playwright/test';
import {readFile,writeFile} from 'node:fs/promises';
import {createServer} from 'node:http';
import assert from 'node:assert/strict';
import path from 'node:path';
const root='/tmp/flutter-fresh-canonical';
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
const results=[];
try {
 await page.goto('http://127.0.0.1:'+s.address().port);await page.locator('canvas').waitFor();
 for(const row of manifest.themeVideos){
  for(const format of ['mp4','webm']){
   const result=await page.evaluate(async({id,format,durationMs,width,height,lastPtsMs})=>{
    const v=document.querySelector('video'),can=document.querySelector('canvas'),ctx=can.getContext('2d',{willReadFrequently:true});can.width=120;can.height=260;
    const event=(name)=>new Promise((ok,rej)=>{let timer=setTimeout(()=>{cleanup();rej(Error(name+' timeout'))},15000);const on=()=>{cleanup();ok()},err=()=>{cleanup();rej(Error(v.error?.message||'video error'))},cleanup=()=>{clearTimeout(timer);v.removeEventListener(name,on);v.removeEventListener('error',err)};v.addEventListener(name,on,{once:true});v.addEventListener('error',err,{once:true});});
    v.pause();v.removeAttribute('src');v.load();
    let loaded=event('loadeddata');v.src='flutter/'+id+'.'+format;v.load();await loaded;
    const duration=v.duration;
    const compare=async(kind)=>{
     ctx.drawImage(v,0,0,120,260);const actual=ctx.getImageData(0,0,120,260).data;
     const im=new Image();im.src='evidence/'+id+'-decoded-'+kind+'.png';await im.decode();ctx.drawImage(im,0,0,120,260);
     const expected=ctx.getImageData(0,0,120,260).data;let sum=0;
     for(let i=0;i<actual.length;i++)if(i%4!==3)sum+=Math.abs(actual[i]-expected[i]);
     return sum/(120*260*3);
    };
    const initial=await compare('first');
    // The true last native sample is available before its original measured end, not a synthetic freeze.
    const seeked=event('seeked');v.currentTime=(lastPtsMs+durationMs)/2000;await seeked;
    if(v.readyState<2)await event('loadeddata');
    const terminal=await compare('last');
    const at=v.currentTime;
    const ended=event('ended');await v.play();await ended;
    const after=await compare('last');
    return {durationMs:duration*1000,initialMAE:initial,terminalMAE:terminal,endedMAE:after,seekMs:at*1000,width:v.videoWidth,height:v.videoHeight,ended:v.ended,decoded:v.getVideoPlaybackQuality().totalVideoFrames};
   },{id:row.componentId+"."+row.theme,format,durationMs:row.durationMs,width:row.width,height:row.height,lastPtsMs:row.captureDetails.nativePresentationExtent.nativePtsTicks.at(-1)*1000/90000});
   assert(Math.abs(result.durationMs-row.durationMs)<=2,JSON.stringify({id:row.componentId,format,result,expected:row.durationMs}));
   assert(result.width===row.width&&result.height===row.height&&result.ended&&result.decoded>0);
   assert(result.initialMAE<8&&result.terminalMAE<8&&result.endedMAE<8,JSON.stringify({id:row.componentId,format,result}));
   results.push({componentId:row.componentId,theme:row.theme,format,...result});console.log(row.componentId,format,'PASS',result);
  }
 }
 await writeFile(root+'/chrome-playback.json',JSON.stringify({browser:await browser.version(),results},null,2)+'\n');
}finally{await browser.close();s.close();}
