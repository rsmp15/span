import {chromium,expect} from '@playwright/test';
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
const root='http://127.0.0.1:8766',bezelSha="58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16";
assert.equal(createHash("sha256").update(await readFile(new URL("../public/frames/user-iphone-bezel.png",import.meta.url))).digest("hex"),bezelSha);
const maskSha="19f2eed3f12574b80909e2d9eff22db453af58085aa5a09d9053eee832e4b4d7";assert.equal(createHash("sha256").update(await readFile(new URL("../public/frames/user-iphone-screen-mask.png",import.meta.url))).digest("hex"),maskSha);
await mkdir('test-output',{recursive:true});
async function verifyFocusedViewport(page,frame,label){
 await expect.poll(async()=>frame.evaluate(el=>{const v=window.visualViewport,r=el.getBoundingClientRect(),top=v?.offsetTop??0,bottom=top+(v?.height??innerHeight),h=document.querySelector("#nd-subnav")?.getBoundingClientRect();return r.top>=Math.max(top,h?.bottom??top)+4&&r.bottom<=bottom-4;}),{timeout:5000,message:label+" actual focus keeps complete hardware in unobstructed visual viewport"}).toBe(true);
 const box=await frame.evaluate(el=>{const r=el.getBoundingClientRect(),h=document.querySelector("#nd-subnav")?.getBoundingClientRect(),v=window.visualViewport;return {phoneTop:r.top,phoneBottom:r.bottom,headerBottom:h?.bottom??0,viewportTop:v?.offsetTop??0,viewportHeight:v?.height??innerHeight};});
 console.log("PASS actual unobstructed focus viewport",label,JSON.stringify(box));
 return box;
}
async function verifyProvidedBezel(page,frame,label,visual=false){
 await expect(frame).toHaveAttribute("data-presentation-frame","provided");
 const bezel=frame.locator("[data-owner-supplied-bezel]");
 await expect(bezel).toBeVisible();
 await expect(bezel).toHaveAttribute("src","./frames/user-iphone-bezel.png");
 await expect.poll(()=>bezel.evaluate(i=>i.complete&&i.naturalWidth===1350&&i.naturalHeight===2760)).toBe(true);
 const geom=await frame.evaluate(el=>{
  const r=el.getBoundingClientRect(),b=el.querySelector("[data-owner-supplied-bezel]").getBoundingClientRect(),st=el.closest(".native-landscape-stage,.native-thumbnail-stage").getBoundingClientRect(),content=el.querySelector(".native-device-content"),source=content.querySelector("video,img[data-native-thumbnail],img[data-native-still-thumbnail],img[data-native-still-image]"),c=content.getBoundingClientRect();
  const dim=source?(source.tagName==="VIDEO"?[source.videoWidth,source.videoHeight]:[source.naturalWidth,source.naturalHeight]):[0,0];
  const screen=el.querySelector(".native-device-screen"),sr=screen.getBoundingClientRect(),cs=getComputedStyle(el),sc=getComputedStyle(content),matrix=new DOMMatrixReadOnly(cs.transform==="none"?undefined:cs.transform),cw=parseFloat(sc.width),ch=parseFloat(sc.height);
  return {r:{x:r.x,y:r.y,w:r.width,h:r.height},b:{x:b.x,y:b.y,w:b.width,h:b.height},stage:{x:st.x,y:st.y,w:st.width,h:st.height},screen:{x:sr.x,y:sr.y,w:sr.width,h:sr.height,mask:getComputedStyle(screen).maskImage},content:{x:c.x,y:c.y,w:c.width,h:c.height,baseW:cw,baseH:ch,transform:sc.transform},dim,sourcePlatform:el.dataset.sourcePlatform,islandPresentation:el.dataset.islandPresentation,sourceIdentity:el.dataset.nativeSourceIdentity,hardwareMask:getComputedStyle(el.querySelector("[data-owner-supplied-bezel]")).maskImage,clip:getComputedStyle(screen).overflow,outerTransform:cs.transform,scale:matrix.a,scaleY:matrix.d,skewX:matrix.c,skewY:matrix.b};
 });
 assert.ok(geom.r.w>50&&geom.r.h>100&&Math.abs(geom.r.w/geom.r.h-1350/2760)<.012,label+" exact frame aspect");
 assert.ok(Math.abs(geom.r.x-geom.b.x)<1.1&&Math.abs(geom.r.y-geom.b.y)<1.1&&Math.abs(geom.r.w-geom.b.w)<1.1&&Math.abs(geom.r.h-geom.b.h)<1.1,label+" hardware covers complete outer frame");
 assert.ok(geom.r.x>=geom.stage.x-1&&geom.r.y>=geom.stage.y-1&&geom.r.x+geom.r.w<=geom.stage.x+geom.stage.w+1&&geom.r.y+geom.r.h<=geom.stage.y+geom.stage.h+1,label+" frame is not clipped by stage");
 assert.ok(geom.clip==="hidden"&&geom.content.transform==="none",label+" exact aperture clipping and no screen-only transform");
 if(geom.islandPresentation==="recorded-native")assert(geom.sourcePlatform==="ios"&&geom.screen.mask.includes("user-iphone-native-island-screen-mask.png")&&geom.hardwareMask.includes("user-iphone-hardware-rim-mask.png"),label+" genuine native island shown; only duplicate owner island overlay suppressed");
 else assert(geom.screen.mask.includes("user-iphone-screen-mask.png")&&geom.hardwareMask==="none",label+" unchanged provided hardware island");
 assert.ok(Math.abs(geom.scale-geom.scaleY)<.0001&&Math.abs(geom.skewX)<.0001&&Math.abs(geom.skewY)<.0001&&geom.scale>=.999&&geom.scale<=1.421,label+" single uniform composite matrix");
 assert.ok(Math.abs(geom.content.w/geom.content.baseW-geom.scale)<.025&&Math.abs(geom.content.h/geom.content.baseH-geom.scale)<.025,label+" hardware and actual source share identical scale");
 assert.ok(Math.abs((geom.screen.x-geom.r.x)/geom.r.w-72/1350)<.006&&Math.abs((geom.screen.y-geom.r.y)/geom.r.h-69/2760)<.006&&Math.abs(geom.screen.w/geom.r.w-1206/1350)<.006&&Math.abs(geom.screen.h/geom.r.h-2622/2760)<.006,label+" exact transparent aperture geometry");
 assert.ok(geom.content.x>=geom.screen.x-1&&geom.content.y>=geom.screen.y-1&&geom.content.x+geom.content.w<=geom.screen.x+geom.screen.w+1&&geom.content.y+geom.content.h<=geom.screen.y+geom.screen.h+1,label+" contained actual native pixels without aspect crop");
 if(geom.dim[0]>0&&geom.dim[1]>0)assert.ok(Math.abs(geom.content.w/geom.content.h-geom.dim[0]/geom.dim[1])<.015,label+" native source aspect unchanged");
 if(visual&&!process.env.SPAN_SKIP_THUMBNAILS){
  await mkdir("test-output",{recursive:true});
  const bytes=await frame.screenshot({path:"test-output/bezel-"+label+".png"});
  // Browser-rasterize the exact independent source at the same fractional CSS geometry.
  // Two contrasting backgrounds reveal genuinely opaque source pixels independently of native content.
  const afterShot=await frame.boundingBox();assert.ok(afterShot,label+" reference geometry");
  const actualViewport=await page.screenshot();const viewportGeometry=await page.evaluate(()=>({width:innerWidth,height:innerHeight}));
  await frame.evaluate((el)=>{
   const r=el.getBoundingClientRect(),source=el.querySelector("[data-owner-supplied-bezel]"),style=getComputedStyle(el),matrix=new DOMMatrixReadOnly(style.transform==="none"?undefined:style.transform),w=r.width/matrix.a,h=r.height/matrix.d,left=r.x+r.width/2-matrix.e-w/2,top=r.y+r.height/2-matrix.f-h/2;
   const div=document.createElement("div");div.id="span-independent-bezel-raster-reference";div.setAttribute("aria-hidden","true");
   Object.assign(div.style,{position:"fixed",left:left+"px",top:top+"px",width:w+"px",height:h+"px",transform:style.transform,transformOrigin:"center center",zIndex:"2147483647",background:"rgb(255,0,255)",margin:"0",padding:"0",border:"none",overflow:"hidden",pointerEvents:"none"});
   const im=new Image();im.src=source.getAttribute("src");const ownerStyle=getComputedStyle(source);Object.assign(im.style,{position:"absolute",inset:"0",width:"100%",height:"100%",objectFit:"fill",display:"block",margin:"0",padding:"0",border:"none",maskImage:ownerStyle.maskImage,maskMode:"alpha",maskSize:"100% 100%",maskRepeat:"no-repeat"});div.append(im);document.body.append(div);
  });
  const reference=page.locator("#span-independent-bezel-raster-reference");
  let magenta,green;
  try{
   await expect.poll(()=>reference.locator("img").evaluate(x=>x.complete&&x.naturalWidth===1350&&x.naturalHeight===2760)).toBe(true);
   const rb=await reference.boundingBox();assert.ok(rb&&Math.abs(rb.x-afterShot.x)<.1&&Math.abs(rb.y-afterShot.y)<.1&&Math.abs(rb.width-afterShot.width)<.1&&Math.abs(rb.height-afterShot.height)<.1,label+" independent raster has identical fractional CSS geometry");
   await reference.screenshot({path:"test-output/bezel-"+label+"-reference-opaque-mask.png"});magenta=await page.screenshot();
   await reference.evaluate(x=>x.style.background="rgb(0,255,0)");green=await page.screenshot();
  }finally{await reference.evaluate(x=>x.remove()).catch(()=>{});}
  const proof=await page.evaluate(async({actualPng,magentaPng,greenPng,box,viewport})=>{
   const load=async png=>{const im=new Image();im.src="data:image/png;base64,"+png;await im.decode();return im;};
   const [shot,refM,refG]=await Promise.all([load(actualPng),load(magentaPng),load(greenPng)]),vw=shot.naturalWidth,vh=shot.naturalHeight;
   if(refM.naturalWidth!==vw||refG.naturalWidth!==vw||refM.naturalHeight!==vh||refG.naturalHeight!==vh)throw Error("Independent same-viewport raster dimensions differ");
   // Compare exactly one identical viewport pixel rectangle in all three real browser screenshots.
   // No resizing/resampling and no separate locator screenshot rounding at fractional transformed edges.
   const sx=vw/viewport.width,sy=vh/viewport.height,left=Math.floor(box.x*sx),top=Math.floor(box.y*sy),right=Math.ceil((box.x+box.width)*sx),bottom=Math.ceil((box.y+box.height)*sy),w=right-left,h=bottom-top;
   if(left<0||top<0||right>vw||bottom>vh)throw Error("Complete actual bezel must be in visible viewport for pixel comparison "+JSON.stringify({left,top,right,bottom,vw,vh,box,viewport}));
   const canvas=document.createElement("canvas");canvas.width=vw;canvas.height=vh;const ctx=canvas.getContext("2d",{willReadFrequently:true});
   const pix=im=>{ctx.clearRect(0,0,vw,vh);ctx.drawImage(im,0,0);return ctx.getImageData(left,top,w,h).data;};
   const actual=pix(shot),expected=pix(refM),opposite=pix(refG);
   const opaque=p=>Math.max(...[0,1,2].map(c=>Math.abs(expected[p+c]-opposite[p+c])))<=2;
   let total=0,count=0,close=0;const palette=new Set();
   for(let y=2;y<h-2;y++)for(let x=2;x<w-2;x++){
    const p=(y*w+x)*4;
    if(!opaque(p)||!opaque(p-4)||!opaque(p+4)||!opaque(p-w*4)||!opaque(p+w*4))continue;
    const delta=[0,1,2].map(c=>Math.abs(actual[p+c]-expected[p+c]));total+=delta[0]+delta[1]+delta[2];if(Math.max(...delta)<32)close++;
    palette.add(Math.floor(expected[p]/8)+"/"+Math.floor(expected[p+1]/8)+"/"+Math.floor(expected[p+2]/8));count++;
   }
   return {w,h,count,palette:palette.size,mae:total/Math.max(1,count*3),close:close/Math.max(1,count),reference:"independent same-viewport browser raster, identical pixel rect, two backgrounds opaque proof"};
  },{actualPng:actualViewport.toString("base64"),magentaPng:magenta.toString("base64"),greenPng:green.toString("base64"),box:afterShot,viewport:viewportGeometry});
  assert.ok(proof.count>Math.max(60,Math.floor(proof.w*proof.h*.0015))&&proof.palette>3&&proof.mae<18&&proof.close>.7,label+" rendered hardware pixel match: "+JSON.stringify(proof));
  console.log("PASS actual rendered owner hardware pixels",label,JSON.stringify(proof),JSON.stringify(geom));
 }
 return geom;
}


const manifest=JSON.parse(await readFile(new URL("../public/native-videos/manifest.json",import.meta.url),"utf8"));
const events=JSON.parse(await readFile(new URL("../src/native-presentation-events.json",import.meta.url),"utf8"));
const islandEvidence=JSON.parse(await readFile(new URL("../public/frames/native-island-source-evidence.json",import.meta.url),"utf8"));assert(islandEvidence.entries.filter(x=>x.actualWiderNativeIslandVerified&&x.sourceKind==="recording").length===117&&islandEvidence.entries.filter(x=>!x.actualWiderNativeIslandVerified&&x.sourceKind==="still").length===27);
const event=events.find(x=>x.componentId==="button"&&x.framework==="kotlin"&&!x.nativeMarker);
const clip=manifest.videos.find(x=>x.componentId==="button"&&x.framework==="kotlin");
assert(event&&clip&&event.sourceSha256===clip.sha256&&event.responseMs+1300<clip.durationMs,"Exact native guide identity");
async function actualMaskSentinel(page,phone,label){
 // Test-only sentinel under the exact connected mask: no change to captured media or visual presentation evidence.
 const nativeIsland=await phone.getAttribute("data-island-presentation")==="recorded-native";
 const backup=await phone.evaluate(el=>{const screen=el.querySelector(".native-device-screen"),content=el.querySelector(".native-device-content");const old=[screen.style.background,content.style.visibility];screen.style.background="rgb(255, 0, 255)";content.style.visibility="hidden";return old;});
 let png;
 try{png=await phone.screenshot({path:"test-output/aperture-sentinel-"+label+".png"});}
 finally{await phone.evaluate((el,old)=>{el.querySelector(".native-device-screen").style.background=old[0];el.querySelector(".native-device-content").style.visibility=old[1];},backup);}
 const proof=await page.evaluate(async({base64,nativeIsland})=>{
  const image=new Image();image.src="data:image/png;base64,"+base64;await image.decode();const c=document.createElement("canvas");c.width=image.naturalWidth;c.height=image.naturalHeight;const ctx=c.getContext("2d",{willReadFrequently:true});ctx.drawImage(image,0,0);
  const sample=(x,y)=>{const px=Math.round(x/1350*c.width),py=Math.round(y/2760*c.height);const vals=[];for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++){const p=ctx.getImageData(px+dx,py+dy,1,1).data;vals.push(p[0]>230&&p[1]<25&&p[2]>230?1:0);}return vals.reduce((a,b)=>a+b,0);};
  return {width:c.width,height:c.height,inside:[sample(675,500),sample(200,300),sample(300,100),sample(675,2650),...(nativeIsland?[sample(675,180)]:[])],outside:[sample(80,100),sample(20,20),sample(100,100),...(nativeIsland?[]:[sample(675,180)])],nativeIsland};
 },{base64:png.toString("base64"),nativeIsland});
 assert.ok(proof.inside.every(n=>n>=7)&&proof.outside.every(n=>n===0),label+" actual mask interior/exterior/Dynamic Island pixels "+JSON.stringify(proof));
 return proof;
}
async function verifyMatte(page,phone,video,label){
 await expect(phone).toHaveAttribute("data-native-fit","source-aspect");
 await expect.poll(()=>phone.getAttribute("data-native-matte-source"),{timeout:10000}).toBe("actual-edge");
 const data=await phone.evaluate(el=>{const screen=el.querySelector(".native-device-screen"),content=el.querySelector(".native-device-content"),v=content.querySelector("video"),matte=getComputedStyle(screen).backgroundColor;
  const canvas=document.createElement("canvas");canvas.width=32;canvas.height=64;const ctx=canvas.getContext("2d",{willReadFrequently:true});ctx.drawImage(v,0,0,32,64);const p=ctx.getImageData(0,0,32,64).data,levels=[];
  const sample=(x,y)=>{let i=(y*32+x)*4;if(p[i+3]>=240)levels.push(Math.round((p[i]+p[i+1]+p[i+2])/3));};for(let y=6;y<58;y++)for(const x of [1,2,29,30])sample(x,y);for(let x=4;x<28;x++)for(const y of [1,2,61,62])sample(x,y);levels.sort((a,b)=>a-b);
  return {matte,edgeMedian:levels[Math.floor(levels.length/2)],sourceAspect:[v.videoWidth,v.videoHeight],contentAspect:[content.getBoundingClientRect().width,content.getBoundingClientRect().height]};
 });
 const rgb=data.matte.match(/\d+/g).map(Number);assert(rgb.length===3&&rgb[0]===rgb[1]&&rgb[1]===rgb[2]&&Math.abs(rgb[0]-data.edgeMedian)<=12,label+" neutral presentation matte actually matches native source edge "+JSON.stringify(data));
 return data;
}
async function seekActual(video,ms){
 await video.evaluate(async(v,t)=>{v.pause();if(Math.abs(v.currentTime-t/1000)>.002){await new Promise((ok,rej)=>{const timer=setTimeout(()=>rej(Error("Real video seek timeout")),10000);v.addEventListener("seeked",()=>{clearTimeout(timer);ok();},{once:true});v.currentTime=t/1000;});}if(v.readyState<2)await new Promise(ok=>v.addEventListener("loadeddata",ok,{once:true}));await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));},ms);
 return await video.evaluate(v=>v.currentTime*1000);
}
async function verifyRecordedIsland(page,phone,label){
 const identity=await phone.getAttribute("data-native-source-identity"),source=islandEvidence.entries.find(x=>x.sourceSha256===identity&&x.actualWiderNativeIslandVerified);
 assert(source&&source.sourceKind==="recording",label+" exact checksum-bound wider native island evidence");
 await expect(phone).toHaveAttribute("data-island-presentation","recorded-native");
 const screenshot=await page.screenshot({path:"test-output/native-island-"+label+".png"});
 // Independent raw decode: preserve the original base CSS raster and apply precisely
 // the same composite matrix; drawing at a larger target canvas skips browser scaling.
 const geometry=await phone.evaluate((el,bbox)=>{
  const content=el.querySelector(".native-device-content"),video=content.querySelector("video"),rect=video.getBoundingClientRect(),r=el.getBoundingClientRect(),style=getComputedStyle(el),matrix=new DOMMatrixReadOnly(style.transform==="none"?undefined:style.transform),w=r.width/matrix.a,h=r.height/matrix.d,left=r.x+r.width/2-matrix.e-w/2,top=r.y+r.height/2-matrix.f-h/2;
  const ref=document.createElement("div");ref.id="span-independent-native-source-raster";ref.setAttribute("aria-hidden","true");Object.assign(ref.style,{position:"fixed",left:left+"px",top:top+"px",width:w+"px",height:h+"px",transform:style.transform,transformOrigin:"center center",zIndex:"2147483647",pointerEvents:"none",overflow:"visible",margin:"0",padding:"0",border:"none"});
  const canvas=document.createElement("canvas");canvas.width=video.videoWidth;canvas.height=video.videoHeight;
  canvas.getContext("2d",{willReadFrequently:true}).drawImage(video,0,0);
  Object.assign(canvas.style,{position:"absolute",left:(rect.x-r.x)/matrix.a+"px",top:(rect.y-r.y)/matrix.d+"px",width:rect.width/matrix.a+"px",height:rect.height/matrix.d+"px",display:"block",margin:"0",padding:"0",border:"none"});
  ref.append(canvas);document.body.append(ref);return {rect:{x:rect.x,y:rect.y,w:rect.width,h:rect.height},viewport:{w:innerWidth,h:innerHeight},sourceWidth:video.videoWidth,sourceHeight:video.videoHeight,bbox};
 },source.proof.sourceBoundingBoxPx);
 const reference=await page.screenshot({path:"test-output/native-island-reference-"+label+".png"});
 await page.locator("#span-independent-native-source-raster").evaluate(el=>el.remove());
 const proof=await page.evaluate(async({actualPng,sourcePng,g})=>{
  const a=new Image(),b=new Image();a.src="data:image/png;base64,"+actualPng;b.src="data:image/png;base64,"+sourcePng;await Promise.all([a.decode(),b.decode()]);
  const w=a.naturalWidth,h=a.naturalHeight,sx=w/g.viewport.w,sy=h/g.viewport.h,rect=g.rect,bbox=g.bbox;
  if(b.naturalWidth!==w||b.naturalHeight!==h)throw Error("independent source viewport changed");
  const canvas=document.createElement("canvas");canvas.width=w;canvas.height=h;const ctx=canvas.getContext("2d",{willReadFrequently:true});
  const x=Math.floor((rect.x+(bbox[0]-20)*rect.w/g.sourceWidth)*sx),y=Math.floor((rect.y+(bbox[1]-10)*rect.h/g.sourceHeight)*sy),right=Math.ceil((rect.x+(bbox[2]+20)*rect.w/g.sourceWidth)*sx),bottom=Math.ceil((rect.y+(bbox[3]+10)*rect.h/g.sourceHeight)*sy),rw=right-x,rh=bottom-y;
  ctx.drawImage(a,0,0);const actual=ctx.getImageData(x,y,rw,rh).data;ctx.clearRect(0,0,w,h);ctx.drawImage(b,0,0);const expected=ctx.getImageData(x,y,rw,rh).data;
  let total=0,agreement=0,dark=0;const bounds=[[w,h,0,0],[w,h,0,0]];for(let i=0;i<actual.length;i+=4){
   for(let c=0;c<3;c++)total+=Math.abs(actual[i+c]-expected[i+c]);
   const aa=Math.max(actual[i],actual[i+1],actual[i+2])<55,bb=Math.max(expected[i],expected[i+1],expected[i+2])<55;if(aa===bb)agreement++;if(bb)dark++;
   for(const [j,hit] of [[0,aa],[1,bb]])if(hit){const px=x+(i/4)%rw,py=y+Math.floor(i/4/rw);bounds[j][0]=Math.min(bounds[j][0],px);bounds[j][1]=Math.min(bounds[j][1],py);bounds[j][2]=Math.max(bounds[j][2],px);bounds[j][3]=Math.max(bounds[j][3],py);}
  }
  return {width:rw,height:rh,mae:total/(rw*rh*3),shapeAgreement:agreement/(rw*rh),actualNativeDarkPixels:dark,actualDarkBounds:bounds[0],independentSourceDarkBounds:bounds[1],sourceWidth:g.sourceWidth,sourceHeight:g.sourceHeight};
 },{actualPng:screenshot.toString("base64"),sourcePng:reference.toString("base64"),g:geometry});
 assert(proof.actualNativeDarkPixels>40&&proof.mae<12&&proof.shapeAgreement>.94,label+" original native island pixel silhouette, no duplicate overlay "+JSON.stringify(proof));return proof;
}

async function verifyPhysicalSourceEdge(page,phone,label){
 const geometry=await phone.evaluate(el=>{
  const c=el.querySelector(".native-device-content"),v=c.querySelector("video"),r=c.getBoundingClientRect();
  const canvas=document.createElement("canvas");canvas.width=v.videoWidth;canvas.height=v.videoHeight;const ctx=canvas.getContext("2d",{willReadFrequently:true});ctx.drawImage(v,0,0);const levels=[];
  for(let y=v.videoHeight-8;y<v.videoHeight;y++)for(let x=Math.floor(v.videoWidth*.2);x<v.videoWidth*.8;x+=4){const p=ctx.getImageData(x,y,1,1).data;levels.push(Math.round((p[0]+p[1]+p[2])/3));}levels.sort((a,b)=>a-b);
  return {rect:{x:r.x,y:r.y,w:r.width,h:r.height},sourceBottomMedian:levels[Math.floor(levels.length/2)],viewport:{width:innerWidth,height:innerHeight},matte:getComputedStyle(el.querySelector(".native-device-screen")).backgroundColor,mediaBackdrop:getComputedStyle(v).backgroundColor};
 });
 const shot=await page.screenshot({path:"test-output/physical-edge-"+label+".png"});
 const rows=await page.evaluate(async({png,geometry})=>{
  const im=new Image();im.src="data:image/png;base64,"+png;await im.decode();const canvas=document.createElement("canvas");canvas.width=im.naturalWidth;canvas.height=im.naturalHeight;const ctx=canvas.getContext("2d",{willReadFrequently:true});ctx.drawImage(im,0,0);
  const sx=canvas.width/geometry.viewport.width,sy=canvas.height/geometry.viewport.height,r=geometry.rect,values=[];
  const bottom=r.y+r.h;
  // Sample the actual physical raster on both sides of the source-to-matte edge,
  // including the fractional line that previously became black on composite scaling.
  for(let dy=-2;dy<=2;dy++){const y=Math.floor(bottom*sy)+dy;const luminance=[];
   for(let x=Math.floor((r.x+r.w*.2)*sx);x<Math.floor((r.x+r.w*.8)*sx);x++){const p=ctx.getImageData(x,y,1,1).data;luminance.push(Math.round((p[0]+p[1]+p[2])/3));}
   luminance.sort((a,b)=>a-b);values.push({dy,median:luminance[Math.floor(luminance.length/2)],darkFraction:luminance.filter(x=>x<80).length/luminance.length});}
  return values;
 },{png:shot.toString("base64"),geometry});
 // The exact native Button source has a light bottom edge (direct raw and browser decoded pixels), not a legitimate black border.
 assert(geometry.sourceBottomMedian>=220&&geometry.matte===geometry.mediaBackdrop,label+" neutral source-edge backdrop "+JSON.stringify(geometry));
 assert(rows.every(x=>x.median>=geometry.sourceBottomMedian-32&&x.darkFraction<.05),label+" no artificial black seam at actual zoomed source edge "+JSON.stringify({rows,geometry}));
 return {geometry,rows};
}

const browser=await chromium.launch({headless:true,args:["--no-sandbox","--disable-dev-shm-usage"]});const rows=[];
try{
 for(const width of [320,390,430,1440])for(const theme of ["dark","light"]){
  const desktop=width===1440,ctx=await browser.newContext({viewport:{width,height:desktop?900:844},isMobile:!desktop,hasTouch:!desktop,reducedMotion:"no-preference"}),p=await ctx.newPage();
  await p.goto(root+"/?theme="+theme,{waitUntil:"domcontentloaded"});await expect(p.locator("html")).toHaveAttribute("data-theme",theme);
  const card=p.locator('#nd-page a[href^="?component=button"]').first();
  await card.scrollIntoViewIfNeeded();const gallery=card.locator(".native-thumbnail-phone");await expect(gallery).toHaveAttribute("data-source-platform","android");
  const galleryBase=await verifyProvidedBezel(p,gallery,"composite-"+width+"-"+theme+"-gallery-rest",true);
  if(desktop){await card.hover();await expect(gallery).toHaveAttribute("data-guided-thumb","true");await expect.poll(()=>gallery.evaluate(el=>new DOMMatrixReadOnly(getComputedStyle(el).transform).a)).toBeCloseTo(1.22,2);const g=await verifyProvidedBezel(p,gallery,"composite-"+width+"-"+theme+"-gallery-zoom",true);assert(g.scale>1.2&&Math.abs(g.r.w/galleryBase.r.w-g.content.w/galleryBase.content.w)<.025);}
  await p.screenshot({path:"test-output/composite-"+width+"-"+theme+"-gallery-viewport.png"});
  await p.locator("#native-thumbnail-framework").selectOption("swiftui");await expect(gallery).toHaveAttribute("data-source-platform","ios");await expect(gallery).toHaveAttribute("data-island-presentation","recorded-native");await card.scrollIntoViewIfNeeded();const iosGallery=await verifyProvidedBezel(p,gallery,"composite-"+width+"-"+theme+"-ios-gallery",true);
  // Actual iOS source matching the supplied transparent aperture, including real status bar.
  await p.goto(root+"/?component=checkbox&framework=swiftui&theme="+theme,{waitUntil:"domcontentloaded"});
  let phone=p.locator(".native-phone-frame"),stage=p.locator(".native-landscape-stage"),video=p.locator("#native-preview-panel video"),focus=p.getByRole("button",{name:"Focus component",exact:true});
  await stage.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));await expect(phone).toHaveAttribute("data-source-platform","ios");await expect.poll(()=>video.evaluate(v=>v.readyState),{timeout:15000}).toBeGreaterThanOrEqual(2);
  // Reduced motion disables auto-guide only, manual focus is still available without animation.
  await p.emulateMedia({reducedMotion:"reduce"});
  const iosRest=await verifyProvidedBezel(p,phone,"composite-"+width+"-"+theme+"-ios-rest",true);
  assert.equal(await phone.getAttribute("data-native-fit"),"matching-aperture");const islandRest=await verifyRecordedIsland(p,phone,width+"-"+theme+"-ios-rest");
  await focus.click();await expect(stage).toHaveAttribute("data-focus","true");await expect.poll(()=>phone.evaluate(el=>new DOMMatrixReadOnly(getComputedStyle(el).transform).a)).toBeCloseTo(1.42,2);
  const iosViewport=await verifyFocusedViewport(p,phone,"composite-"+width+"-"+theme+"-ios-focus");const iosZoom=await verifyProvidedBezel(p,phone,"composite-"+width+"-"+theme+"-ios-focus",true);
  assert(iosZoom.r.w/iosRest.r.w>1.4&&Math.abs(iosZoom.r.w/iosRest.r.w-iosZoom.content.w/iosRest.content.w)<.025);
  const islandZoom=await verifyRecordedIsland(p,phone,width+"-"+theme+"-ios-focus");const aperture=await actualMaskSentinel(p,phone,width+"-"+theme+"-ios-focus");
  await p.screenshot({path:"test-output/composite-"+width+"-"+theme+"-ios-focus-viewport.png"});
  // Actual unframed source, not a second phone mockup.
  await focus.click();await p.getByRole("button",{name:"Provided phone bezel"}).click();await expect(phone).toHaveAttribute("data-presentation-frame","unframed");await expect(phone.locator("[data-owner-supplied-bezel]")).toHaveCount(0);
  const unframed=await phone.evaluate(el=>{const r=el.getBoundingClientRect(),v=el.querySelector("video"),screen=el.querySelector(".native-device-screen");return {ratio:r.width/r.height,source:v.videoWidth/v.videoHeight,mask:getComputedStyle(screen).maskImage};});
  assert(Math.abs(unframed.ratio-unframed.source)<.015&&unframed.mask==="none");
  await p.getByRole("button",{name:"Provided phone bezel"}).click();await expect(phone).toHaveAttribute("data-presentation-frame","provided");
  // Actual old Kotlin 9:16 source uses a truthful neutral edge matte rather than conspicuous black gaps.
  await p.goto(root+"/?component=button&framework=kotlin&theme="+theme,{waitUntil:"domcontentloaded"});await p.emulateMedia({reducedMotion:"no-preference"});
  phone=p.locator(".native-phone-frame");stage=p.locator(".native-landscape-stage");video=p.locator("#native-preview-panel video");
  await stage.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));await expect(stage).toHaveAttribute("data-device-platform","android");
  await expect.poll(()=>video.evaluate(v=>v.readyState),{timeout:15000}).toBeGreaterThanOrEqual(2);await seekActual(video,0);await expect(stage).toHaveAttribute("data-native-presentation","true");
  await expect(phone).toHaveAttribute("data-island-presentation","provided-hardware");const androidRest=await verifyProvidedBezel(p,phone,"composite-"+width+"-"+theme+"-android-rest",true);
  const matte=await verifyMatte(p,phone,video,"actual Android "+width+" "+theme);
  // Use actual media PTS seeks, not an invented animation timeline or synthetic source frame.
  const samples=[];
  for(const [label,t,min,max] of [["early",Math.max(0,event.responseMs-480),1.05,1.4],["peak",event.responseMs,1.39,1.425],["return",event.responseMs+1300,.999,1.025]]){
   const actual=await seekActual(video,t);
   await expect.poll(()=>phone.evaluate(el=>new DOMMatrixReadOnly(getComputedStyle(el).transform).a),{timeout:5000}).toBeGreaterThanOrEqual(min-.001);
   const g=await verifyProvidedBezel(p,phone,"composite-"+width+"-"+theme+"-android-"+label,label==="peak");
   assert(g.scale>=min-.01&&g.scale<=max+.01,label+" actual composite zoom "+g.scale+" at "+actual);
   assert(Math.abs(g.r.w/androidRest.r.w-g.content.w/androidRest.content.w)<.025,"actual hardware/source scale agrees");
   let physicalEdge=null;
   if(label==="peak"){
    physicalEdge=await verifyPhysicalSourceEdge(p,phone,width+"-"+theme+"-android-peak");
    const marker=stage.locator(".native-presentation-pointer");await expect(marker).toBeVisible();
    const m=await marker.evaluate(el=>{const s=getComputedStyle(el),r=el.getBoundingClientRect();return {w:r.width,color:s.backgroundColor,border:s.borderTopWidth,shadow:s.boxShadow,children:el.children.length}});assert(m.w>=13.5&&m.w<=18.7&&m.color==="rgba(128, 128, 128, 0.42)"&&m.border==="0px"&&m.shadow==="none"&&m.children===0);
    await p.screenshot({path:"test-output/composite-"+width+"-"+theme+"-android-peak-viewport.png"});
   }
   await stage.screenshot({path:"test-output/composite-"+width+"-"+theme+"-android-"+label+"-stage.png"});
   samples.push({label,requestedMs:t,actualMediaMs:actual,scale:g.scale,frameBounds:g.r,screenBounds:g.screen,sourceBounds:g.content,physicalEdge});
  }
  // A true native still also uses the same exact fitted aperture and can zoom as one composite.
  await p.goto(root+"/?component=date-picker&framework=swiftui&theme="+theme,{waitUntil:"domcontentloaded"});await p.emulateMedia({reducedMotion:"reduce"});
  phone=p.locator(".native-phone-frame");stage=p.locator(".native-landscape-stage");await stage.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));
  const still=p.locator("[data-native-still-image]");await expect(still).toBeVisible();await expect.poll(()=>still.evaluate(i=>i.complete&&i.naturalWidth>0)).toBe(true);
  // The actual source image has now settled. Center the real stage as the user scrolls to it, independently verify the complete rest viewport before any screenshot helper.
  await stage.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));const stillRestViewport=await verifyFocusedViewport(p,phone,"composite-"+width+"-"+theme+"-still-rest");
  await expect(phone).toHaveAttribute("data-island-presentation","provided-hardware");const stillRest=await verifyProvidedBezel(p,phone,"composite-"+width+"-"+theme+"-still-rest",true);
  await p.getByRole("button",{name:"Focus screenshot",exact:true}).click();await expect.poll(()=>phone.evaluate(el=>new DOMMatrixReadOnly(getComputedStyle(el).transform).a)).toBeCloseTo(1.42,2);
  const stillFocusViewport=await verifyFocusedViewport(p,phone,"composite-"+width+"-"+theme+"-still-focus");const stillZoom=await verifyProvidedBezel(p,phone,"composite-"+width+"-"+theme+"-still-focus",true);
  assert(stillZoom.r.w/stillRest.r.w>1.4&&Math.abs(stillZoom.r.w/stillRest.r.w-stillZoom.content.w/stillRest.content.w)<.025);
  assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),true);
  rows.push({width,theme,gallery:galleryBase,iosGallery,iosRest,iosZoom,iosViewport,islandRest,islandZoom,aperture,unframed,androidRest,matte,samples,stillRest,stillZoom,stillRestViewport,stillFocusViewport});await ctx.close();
 }
 await writeFile("test-output/bezel-composite-proof.json",JSON.stringify({bezelSha256:bezelSha,screenMaskSha256:maskSha,sourceGuideSha256:event.sourceSha256,sourceGuideResponseMs:event.responseMs,rows},null,2)+"\n");
 console.log("PASS real complete source+hardware zoom, exact alpha aperture, actual source-edge matte and responsive galleries/detail at 320/390/430/1440 dark+light");
}finally{await browser.close();}
