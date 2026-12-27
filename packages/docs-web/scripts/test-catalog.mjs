import {chromium,expect} from '@playwright/test';
import presentationEvents from '../src/native-presentation-events.json' with {type:'json'};
import {readFile,mkdir} from 'node:fs/promises';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
const data=JSON.parse(await readFile(new URL('../src/snippets.json',import.meta.url),'utf8'));
const nativeManifest=JSON.parse(await readFile(new URL('../public/native-videos/manifest.json',import.meta.url),'utf8'));
const freshVideos=nativeManifest.themeVideos??[],allMoving=[...nativeManifest.videos,...freshVideos];
const chosen=(framework,id)=>freshVideos.find(v=>v.framework===framework&&v.componentId===id&&v.theme==='light')??freshVideos.find(v=>v.framework===framework&&v.componentId===id&&v.theme==='dark')??nativeManifest.videos.find(v=>v.framework===framework&&v.componentId===id);
const stillManifest=JSON.parse(await readFile(new URL('../src/native-stills.json',import.meta.url),'utf8'));
const currentBenchmarkRaw=await readFile(new URL("../public/native-videos/format-benchmark-current.json",import.meta.url)),currentBenchmarkMeta=JSON.parse(await readFile(new URL("../public/native-videos/format-benchmark-current-meta.json",import.meta.url),"utf8"));
assert.equal(createHash("sha256").update(currentBenchmarkRaw).digest("hex"),currentBenchmarkMeta.evidenceSha256);
const reportRows=JSON.parse(currentBenchmarkRaw);assert.equal(reportRows.length,9);assert.equal(currentBenchmarkMeta.sourceSamples.length,9);assert.ok(reportRows.every(r=>nativeManifest.videos.some(v=>v.framework===r.framework&&v.componentId===r.componentId&&v.sha256===r.sourceSha256)));assert.ok(["measured-this-build","reused-exact-reviewed"].includes(currentBenchmarkMeta.measurement.kind));assert.deepEqual(currentBenchmarkMeta.sourceSamples,reportRows.map(r=>({framework:r.framework,componentId:r.componentId,sourceSha256:r.sourceSha256})));if(currentBenchmarkMeta.measurement.kind==="measured-this-build"&&process.env.GITHUB_RUN_ID){assert.equal(currentBenchmarkMeta.measurement.run,process.env.GITHUB_RUN_ID);assert.equal(currentBenchmarkMeta.buildSourceCommit,process.env.GITHUB_SHA);}
for(const [format,key] of [["H.264 MP4","sample.mp4"],["WebM VP9","sample.webm"],["Animated WebP","sample.webp"],["GIF","sample.gif"]]){const v=currentBenchmarkMeta.medians.find(x=>x.format===format);assert.equal(v.bytes,reportRows.map(r=>r.formats[key].bytes).sort((a,b)=>a-b)[4]);assert.equal(v.firstFrameMs,reportRows.map(r=>r.formats[key].firstFrame.medianMs).sort((a,b)=>a-b)[4]);}

const catalogMetadata=JSON.parse(await readFile(new URL('../../../catalog/components.json',import.meta.url),'utf8')).components;
const baseline=catalogMetadata.filter(c=>['core','motion'].includes(c.family));
const motionIds=baseline.filter(c=>c.family==='motion').map(c=>c.id);
const expanded=catalogMetadata.filter(c=>!['core','motion'].includes(c.family));
const frameworkLabels={flutter:'Flutter',swiftui:'SwiftUI',kotlin:'Kotlin'};
assert.equal(Object.keys(data).length,catalogMetadata.length);
assert.equal(baseline.length,106);
assert.equal(motionIds.length,62);
for(const c of catalogMetadata){const examples=data[c.id];assert.ok(examples,c.id);assert.ok(Object.keys(examples).length>0&&Object.keys(examples).length<=3,c.id);if(baseline.includes(c))assert.equal(Object.keys(examples).length,3,c.id);for(const s of Object.values(examples)){assert.match(s.code,/Span|Motion|dev\.span/);assert.match(s.source,/github\.com\/rsmp15\/span\/blob\//);if(!baseline.includes(c))assert.ok(s.verification?.run&&s.verification?.packageSource,c.id);}}
for(const [id,examples] of Object.entries(data))for(const [lang,entry] of Object.entries(examples))if(entry.copyValidation){assert.equal(createHash("sha256").update(entry.code).digest("hex"),entry.copyValidation.sourceSha256,id+" "+lang+" copy proof digest");assert.ok(entry.source.includes("/blob/"+entry.copyValidation.sourceCommit+"/"));}
const nativeCoverage=JSON.parse(await readFile(new URL("../public/native-coverage.json",import.meta.url),"utf8"));
for(const [key,path] of [["catalogSha256","../../../catalog/components.json"],["snippetsSha256","../src/snippets.json"],["nativeVideoManifestSha256","../public/native-videos/manifest.json"],["nativeStillManifestSha256","../public/native-stills/manifest.json"]])assert.equal(nativeCoverage.provenance[key],createHash("sha256").update(await readFile(new URL(path,import.meta.url))).digest("hex"));
for(const row of nativeCoverage.frameworks){const key=row.framework==="swiftui"?"swift":row.framework,available=Object.entries(data).filter(([,r])=>r[key]).map(([id])=>id),v=[...new Set(allMoving.filter(x=>x.framework===row.framework).map(x=>x.componentId))],s=stillManifest.stills.filter(x=>x.framework===row.framework).map(x=>x.componentId);assert.equal(row.sourceBacked,available.length);assert.equal(row.recordingPairs,nativeManifest.videos.filter(x=>x.framework===row.framework).length);assert.equal(row.anyMovingPairs,v.length);assert.equal(row.stillOnlyPairs,s.filter(id=>!v.includes(id)).length);assert.equal(row.stillRecordingOverlaps,s.filter(id=>v.includes(id)).length);assert.equal(row.noMediaPairs,available.filter(id=>!v.includes(id)&&!s.includes(id)).length);assert.equal(row.copySdkValidatedPairs,available.filter(id=>data[id][key].copyValidation).length);const f=freshVideos.filter(x=>x.framework===row.framework),pairIds=[...new Set(f.map(x=>x.componentId))],both=pairIds.filter(id=>f.some(x=>x.componentId===id&&x.theme==="light")&&f.some(x=>x.componentId===id&&x.theme==="dark"));assert.equal(row.freshThemeRecordings,f.length);assert.equal(row.freshBothThemePairs,both.length);}
const componentPins=JSON.parse(await readFile(new URL('../src/native-video-component-pins.json',import.meta.url),'utf8'));
const finalPins={"kotlin":"e4fbf9b5b5f663fd1abe0bc610c6abfa59d60bdc","flutter":"2d5d427a7bc587415ce110f95c92d09b62fc4003","swift":"a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da"};
for(const [id,examples] of Object.entries(data)) for(const [lang,pin] of Object.entries(finalPins)){const override=componentPins[id]?.[lang==='swift'?'swiftui':lang];if(override||motionIds.includes(id)){const example=examples[lang],exactPin=override??pin;assert.ok(example?.source.includes('/blob/'+exactPin+'/')||(example?.implementation?.includes('/blob/'+exactPin+'/')&&example?.verification?.packageSource.includes('/tree/'+exactPin+'/')&&example?.copyValidation?.sourceCommit&&example.source.includes('/blob/'+example.copyValidation.sourceCommit+'/')),id+' '+lang+' exact native implementation pin and separate copied-source proof when applicable');if(override)assert.ok(examples[lang].verification?.run&&examples[lang].verification?.packageSource,id+' '+lang+' override requires exact native verification');}}
const bezelSha="58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16";
assert.equal(createHash("sha256").update(await readFile(new URL("../public/frames/user-iphone-bezel.png",import.meta.url))).digest("hex"),bezelSha,"Exact owner-supplied PNG must remain byte-identical");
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
  return {r:{x:r.x,y:r.y,w:r.width,h:r.height},b:{x:b.x,y:b.y,w:b.width,h:b.height},stage:{x:st.x,y:st.y,w:st.width,h:st.height},content:{w:c.width,h:c.height},dim,sourcePlatform:el.dataset.sourcePlatform,clip:getComputedStyle(el.querySelector(".native-device-screen")).overflow,outerTransform:getComputedStyle(el).transform};
 });
 assert.ok(geom.r.w>50&&geom.r.h>100&&Math.abs(geom.r.w/geom.r.h-1350/2760)<.012,label+" exact frame aspect");
 assert.ok(Math.abs(geom.r.x-geom.b.x)<1.1&&Math.abs(geom.r.y-geom.b.y)<1.1&&Math.abs(geom.r.w-geom.b.w)<1.1&&Math.abs(geom.r.h-geom.b.h)<1.1,label+" hardware covers complete outer frame");
 assert.ok(geom.r.x>=geom.stage.x-1&&geom.r.y>=geom.stage.y-1&&geom.r.x+geom.r.w<=geom.stage.x+geom.stage.w+1&&geom.r.y+geom.r.h<=geom.stage.y+geom.stage.h+1,label+" frame is not clipped by stage");
 assert.ok(geom.clip==="hidden"&&geom.outerTransform==="none",label+" fixed outer hardware and inner source clipping");
 if(geom.dim[0]>0&&geom.dim[1]>0)assert.ok(Math.abs(geom.content.w/geom.content.h-geom.dim[0]/geom.dim[1])<.015,label+" native source aspect unchanged");
 if(visual&&!process.env.SPAN_SKIP_THUMBNAILS){
  await mkdir("test-output",{recursive:true});
  const bytes=await frame.screenshot({path:"test-output/bezel-"+label+".png"});
  // Browser-rasterize the exact independent source at the same fractional CSS geometry.
  // Two contrasting backgrounds reveal genuinely opaque source pixels independently of native content.
  const afterShot=await frame.boundingBox();assert.ok(afterShot,label+" reference geometry");
  await frame.evaluate((el)=>{
   const r=el.getBoundingClientRect(),source=el.querySelector("[data-owner-supplied-bezel]");
   const div=document.createElement("div");div.id="span-independent-bezel-raster-reference";div.setAttribute("aria-hidden","true");
   Object.assign(div.style,{position:"fixed",left:r.x+"px",top:r.y+"px",width:r.width+"px",height:r.height+"px",zIndex:"2147483647",background:"rgb(255,0,255)",margin:"0",padding:"0",border:"none",overflow:"hidden",pointerEvents:"none"});
   const im=new Image();im.src=source.getAttribute("src");Object.assign(im.style,{position:"absolute",inset:"0",width:"100%",height:"100%",objectFit:"fill",display:"block",margin:"0",padding:"0",border:"none"});div.append(im);document.body.append(div);
  });
  const reference=page.locator("#span-independent-bezel-raster-reference");
  let magenta,green;
  try{
   await expect.poll(()=>reference.locator("img").evaluate(x=>x.complete&&x.naturalWidth===1350&&x.naturalHeight===2760)).toBe(true);
   const rb=await reference.boundingBox();assert.ok(rb&&Math.abs(rb.x-afterShot.x)<.1&&Math.abs(rb.y-afterShot.y)<.1&&Math.abs(rb.width-afterShot.width)<.1&&Math.abs(rb.height-afterShot.height)<.1,label+" independent raster has identical fractional CSS geometry");
   magenta=await reference.screenshot({path:"test-output/bezel-"+label+"-reference-opaque-mask.png"});
   await reference.evaluate(x=>x.style.background="rgb(0,255,0)");green=await reference.screenshot();
  }finally{await reference.evaluate(x=>x.remove()).catch(()=>{});}
  const proof=await page.evaluate(async({actualPng,magentaPng,greenPng})=>{
   const load=async png=>{const im=new Image();im.src="data:image/png;base64,"+png;await im.decode();return im;};
   const [shot,refM,refG]=await Promise.all([load(actualPng),load(magentaPng),load(greenPng)]),w=shot.naturalWidth,h=shot.naturalHeight;
   if(refM.naturalWidth!==w||refG.naturalWidth!==w||refM.naturalHeight!==h||refG.naturalHeight!==h)throw Error("Independent browser raster dimension mismatch");
   const canvas=document.createElement("canvas");canvas.width=w;canvas.height=h;const ctx=canvas.getContext("2d",{willReadFrequently:true});
   const pix=im=>{ctx.clearRect(0,0,w,h);ctx.drawImage(im,0,0);return ctx.getImageData(0,0,w,h).data;};
   const actual=pix(shot),expected=pix(refM),opposite=pix(refG);
   const opaque=p=>Math.max(...[0,1,2].map(c=>Math.abs(expected[p+c]-opposite[p+c])))<=2;
   let total=0,count=0,close=0;const palette=new Set();
   for(let y=2;y<h-2;y++)for(let x=2;x<w-2;x++){
    const p=(y*w+x)*4;
    if(!opaque(p)||!opaque(p-4)||!opaque(p+4)||!opaque(p-w*4)||!opaque(p+w*4))continue;
    const delta=[0,1,2].map(c=>Math.abs(actual[p+c]-expected[p+c]));total+=delta[0]+delta[1]+delta[2];if(Math.max(...delta)<32)close++;
    palette.add(Math.floor(expected[p]/8)+"/"+Math.floor(expected[p+1]/8)+"/"+Math.floor(expected[p+2]/8));count++;
   }
   return {w,h,count,palette:palette.size,mae:total/Math.max(1,count*3),close:close/Math.max(1,count),reference:"independent browser raster, two backgrounds opaque proof"};
  },{actualPng:bytes.toString("base64"),magentaPng:magenta.toString("base64"),greenPng:green.toString("base64")});
  assert.ok(proof.count>Math.max(60,Math.floor(proof.w*proof.h*.0015))&&proof.palette>3&&proof.mae<18&&proof.close>.7,label+" rendered hardware pixel match: "+JSON.stringify(proof));
  console.log("PASS actual rendered owner hardware pixels",label,JSON.stringify(proof),JSON.stringify(geom));
 }
}
const browser=await chromium.launch({headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
try{
 // Actual static still gallery derivative, original fallback, and unchanged detail source.
 const stillSample=stillManifest.stills.find(s=>s.framework==="swiftui"&&s.thumbnail&&!nativeManifest.videos.some(v=>v.framework===s.framework&&v.componentId===s.componentId));
 assert.ok(stillSample,"A genuine SwiftUI still-only gallery source is required");
 const stillGalleryStats=JSON.parse(await readFile(new URL('../public/native-stills/thumbnail-stats.json',import.meta.url),'utf8'));
 assert.equal(stillGalleryStats.stillCount,stillManifest.stills.length);
 assert.equal(stillGalleryStats.optimizedCount,stillManifest.stills.filter(s=>s.thumbnail).length);
 assert.equal(stillGalleryStats.originalBytes,stillManifest.stills.reduce((sum,s)=>sum+s.bytes,0));
 assert.equal(stillGalleryStats.galleryBytes,stillManifest.stills.reduce((sum,s)=>sum+(s.thumbnail?.bytes??s.bytes),0));
 assert.ok(stillGalleryStats.galleryBytes<stillGalleryStats.originalBytes);
 async function verifyActualStillGallery(width,failPreview){
   const ctx=await browser.newContext({viewport:{width,height:width===320?760:950},reducedMotion:"no-preference"});
   try{
     const p=await ctx.newPage();
     if(failPreview)await p.route("**/native-stills/"+stillSample.thumbnail.file,route=>route.abort());
     await p.goto("http://127.0.0.1:8766/",{waitUntil:"networkidle"});
     await p.getByRole("heading",{name:"All Components",exact:true}).waitFor();
     const manifestReady=p.waitForResponse(response=>response.url().endsWith("/native-videos/frameworks/swiftui.json")&&response.ok());
     await p.locator("#native-thumbnail-framework").selectOption("swiftui");
     await manifestReady;
     const card=p.locator('a[href="?component='+stillSample.componentId+'&framework=swiftui"]').filter({has:p.locator(".native-thumbnail-stage")}).first();
     await card.scrollIntoViewIfNeeded();
     const image=card.locator('[data-native-still-thumbnail="'+(failPreview?"original":"optimized")+'"]');
     await expect(image).toBeVisible();
     const selected=failPreview?stillSample:stillSample.thumbnail;
     await expect(image).toHaveAttribute("src","./native-stills/"+selected.file);
     await expect.poll(()=>image.evaluate(i=>i.naturalWidth)).toBe(selected.width);
     await verifyProvidedBezel(p,card.locator('.native-thumbnail-phone'),String(width)+'-still-gallery-'+(failPreview?'fallback':'webp'),true);
     const request=await p.request.get("http://127.0.0.1:8766/native-stills/"+selected.file);
     assert.equal(request.status(),200);
     const bytes=await request.body();
     assert.equal(bytes.length,selected.bytes);
     assert.equal(createHash("sha256").update(bytes).digest("hex"),selected.sha256);
     if(!failPreview&&width>320){await card.hover();await expect(image).toHaveAttribute("data-native-still-thumbnail","optimized");await expect(card.locator('[data-native-thumbnail="animated"]')).toHaveCount(0);await card.focus();await expect(image).toHaveAttribute("data-native-still-thumbnail","optimized");}
     assert.ok(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
     if(!process.env.SPAN_SKIP_THUMBNAILS)await card.screenshot({path:'test-output/native-still-gallery-'+width+'-'+(failPreview?'fallback':'webp')+'.png'});
     await p.goto("http://127.0.0.1:8766/?component="+stillSample.componentId+"&framework=swiftui",{waitUntil:"networkidle"});
     const full=p.locator('[data-native-still-image]');
     await expect(full).toBeVisible();
     await expect(full).toHaveAttribute("src","./native-stills/"+stillSample.file);
     await expect.poll(()=>full.evaluate(i=>i.naturalWidth)).toBe(stillSample.width);
     await verifyProvidedBezel(p,p.locator(".native-phone-frame"),String(width)+"-still-detail-"+(failPreview?"fallback":"webp"),true);
     await expect(p.getByRole("link",{name:"Original screenshot ↓",exact:true})).toHaveAttribute("href","./native-stills/"+stillSample.file);
     console.log("PASS actual static gallery still "+width+"px "+(failPreview?"original fallback":"source-bound optimized WebP")+", exact original detail/download");
   }finally{await ctx.close();}
 }
 for(const width of [1440,320])for(const fail of [false,true])await verifyActualStillGallery(width,fail);
 const context=await browser.newContext({viewport:{width:1440,height:900},permissions:['clipboard-read','clipboard-write']});
 const page=await context.newPage();
 page.setDefaultTimeout(8000);
 await page.goto("http://127.0.0.1:8766/?component=motion-wheel-picker&framework=kotlin",{waitUntil:"networkidle"});
 const wheelPicker=page.locator("[data-source-copy-validation]");await expect(wheelPicker).toBeVisible();await wheelPicker.locator("summary").click();await expect(wheelPicker).toContainText(data["motion-wheel-picker"].kotlin.copyValidation.sourceSha256);
 const pickerCode=page.locator("#native-usage-panel pre code");assert.equal(await pickerCode.textContent(),data["motion-wheel-picker"].kotlin.code);
 assert.ok(!(await pickerCode.textContent()).includes("Unknown motion family"));
 console.log("PASS actual repaired copied Wheel Picker wrapper and separate SDK evidence");
 const pageErrors=[],overviewMP4Requests=[],manifestRequests=[];page.on('pageerror',e=>pageErrors.push(String(e)));page.on("request",r=>{if(/\/native-videos\/.*\.(mp4|webm)(\?|$)/.test(r.url()))overviewMP4Requests.push(r.url());if(/\/native-videos\/.*\.json(\?|$)/.test(r.url()))manifestRequests.push(r.url());});
 await page.goto('http://127.0.0.1:8766/',{waitUntil:'networkidle'});
 await page.getByRole('heading',{name:'All Components',exact:true}).waitFor();
 assert.equal(await page.locator('a[href^="?component="]').count(),catalogMetadata.length*2);
 await page.locator('#nd-toc').waitFor({state:'visible'});
 if(!process.env.SPAN_SKIP_THUMBNAILS&&!nativeManifest.videos.some(v=>v.componentId==="button"&&v.framework==="flutter"&&v.thumbnail)){
   await page.locator('img[src="./previews/button-dark.png"]').waitFor({state:'visible'});
   assert.equal(await page.locator('img[src="./previews/button-dark.png"]').evaluate(img=>img.complete&&img.naturalWidth>0),true);
 }
 // No overview MP4 requests and no initial animated media. Test actual assets only.
 await expect(page.locator('video')).toHaveCount(0);
 await expect(page.locator('[data-native-thumbnail="animated"]')).toHaveCount(0);
 await expect(page.locator("#native-thumbnail-framework")).toHaveValue("flutter");
 const exactFrameResponse=await page.request.get("http://127.0.0.1:8766/frames/user-iphone-bezel.png");assert.equal(exactFrameResponse.status(),200);assert.equal(createHash("sha256").update(await exactFrameResponse.body()).digest("hex"),bezelSha);
 for(const [framework,runtime] of [["flutter","android"],["kotlin","android"],["swiftui","ios"]]){
   const expected=chosen(framework,"button");
   if(!expected?.thumbnail)continue;
   if(framework!=="flutter")await page.locator("#native-thumbnail-framework").selectOption(framework);
   const card=page.locator('#nd-page a[href^="?component=button"]').first();await card.scrollIntoViewIfNeeded();
   await expect(card.locator("[data-native-thumbnail=poster]")).toHaveAttribute("src","./native-videos/"+expected.thumbnail.poster.file);
   await expect(card.locator(".native-thumbnail-phone")).toHaveAttribute("data-source-platform",runtime);
   await verifyProvidedBezel(page,card.locator(".native-thumbnail-phone"),"desktop-gallery-"+framework,true);
   if(framework==="flutter"){await page.locator("#native-thumbnail-frame").selectOption("unframed");await expect(card.locator(".native-thumbnail-phone")).toHaveAttribute("data-presentation-frame","unframed");await expect(card.locator("[data-owner-supplied-bezel]")).toHaveCount(0);await page.locator("#native-thumbnail-frame").selectOption("provided");await expect(card.locator("[data-owner-supplied-bezel]")).toBeVisible();}
 }
 await page.locator("#native-thumbnail-framework").selectOption("flutter");await page.mouse.move(0,0);
 const availableThumb=allMoving.find(v=>v.thumbnail?.animation&&chosen(v.framework,v.componentId)?.sha256===v.sha256);
 if(availableThumb){
   await page.locator('#native-thumbnail-framework').selectOption(availableThumb.framework);
   await page.locator('input[aria-label="Search components"]').fill(availableThumb.componentId.replaceAll('-',' '));
   const card=page.locator('#nd-page a[href^="?component='+availableThumb.componentId+'"]').first();
   await card.scrollIntoViewIfNeeded();
   await expect(card.locator('[data-native-thumbnail="poster"]')).toHaveAttribute('src','./native-videos/'+availableThumb.thumbnail.poster.file);
   const originalPhone=await card.locator(".native-thumbnail-phone").boundingBox(),originalContent=await card.locator(".native-device-content").boundingBox();
   const guidedThumbnail=presentationEvents.some(e=>e.componentId===availableThumb.componentId&&e.framework===availableThumb.framework&&e.sourceSha256===availableThumb.sha256);
   await card.hover();
   await expect(card.locator('[data-native-thumbnail="animated"]')).toHaveAttribute('src','./native-videos/'+availableThumb.thumbnail.animation.file);
   await expect(card.locator('[data-native-thumbnail="animated"]')).toHaveJSProperty('complete',true);
   if(guidedThumbnail){assert.ok(originalPhone&&originalContent);await expect(card.locator(".native-thumbnail-phone")).toHaveAttribute("data-guided-thumb","true");await expect.poll(async()=> (await card.locator(".native-device-content").boundingBox())?.width??0).toBeGreaterThan(originalContent.width*1.25);const frameNow=await card.locator(".native-thumbnail-phone").boundingBox();assert.ok(Math.abs(frameNow.width-originalPhone.width)<1.1);await verifyProvidedBezel(page,card.locator(".native-thumbnail-phone"),"desktop-guided-gallery-"+availableThumb.framework,true);}
   await page.emulateMedia({reducedMotion:'reduce'});
   await expect(card.locator('[data-native-thumbnail="poster"]')).toBeVisible();
   if(guidedThumbnail)await expect(card.locator(".native-thumbnail-phone")).toHaveAttribute("data-guided-thumb","false");
   await page.mouse.move(0,0);
   await page.emulateMedia({reducedMotion:'no-preference'});
   await page.locator('input[aria-label="Search components"]').fill('');
   await page.locator('#native-thumbnail-framework').selectOption('flutter');
 }
 assert.deepEqual(overviewMP4Requests,[], 'No overview MP4 or WebM requests');
 assert.ok(manifestRequests.some(url=>url.endsWith('/native-videos/frameworks/flutter.json')),'Gallery requested its selected framework manifest');
 assert.ok(!manifestRequests.some(url=>url.endsWith('/native-videos/manifest.json')),'Gallery does not load full canonical metadata');
 await mkdir('test-output',{recursive:true});
 if(!process.env.SPAN_SKIP_THUMBNAILS) await page.screenshot({path:'test-output/docs-overview.png'});
 await page.locator('input[aria-label="Search components"]').fill('button');
 await page.locator('#nd-page a[href^="?component=button"]').waitFor();
 assert.equal(await page.locator('#nd-page a[href="?component=accordion"]').count(),0);
 await page.locator('#nd-page a[href^="?component=button"]').click();
 await page.getByRole('heading',{name:'Button',exact:true}).waitFor();
 await expect.poll(()=>manifestRequests.some(url=>url.endsWith('/native-videos/components/button.json'))).toBe(true);
 assert.ok(!manifestRequests.some(url=>url.endsWith('/native-videos/manifest.json')),'Detail does not load full canonical metadata');
 await expect(page.getByRole('tab',{name:'Native video',exact:true})).toHaveAttribute('aria-selected','true');
 // Switching framework in native mode must also update exact displayed usage code.
 for(const [framework,key] of [['flutter','flutter'],['swiftui','swift'],['kotlin','kotlin']]){
   await page.getByRole('tab',{name:frameworkLabels[framework],exact:true}).click();
   await expect(page.locator('#native-usage-panel pre')).toHaveText(data.button[key].code);
   const clip=chosen(framework,'button');
   if(clip){
     const video=page.locator('#native-preview-panel video');
     await expect(video).toBeVisible();
     await expect(video).toHaveAttribute('src','./native-videos/'+(clip.webm&&(clip.webm.purpose==='smaller'||!await video.evaluate(v=>Boolean(v.canPlayType('video/mp4; codecs="avc1.42E01E"'))))?clip.webm.file:clip.file));
   }else{
     await expect(page.locator('[data-native-video-unavailable="true"]')).toContainText('No verified '+(framework==='kotlin'?'Kotlin Compose':frameworkLabels[framework])+' recording');
     await expect(page.locator('#native-preview-panel video')).toHaveCount(0);
     await expect(page.locator('#native-preview-panel .span-web-demo')).toBeVisible();
   }
 }
 await page.getByRole('tab',{name:'Flutter',exact:true}).click();
 await page.getByRole('tab',{name:'Flutter',exact:true}).press('ArrowRight');
 await expect(page.getByRole('tab',{name:'SwiftUI',exact:true})).toHaveAttribute('aria-selected','true');
 await expect(page.locator('#native-usage-panel pre')).toHaveText(data.button.swift.code);
 assert.equal(new URL(page.url()).searchParams.get('framework'),'swiftui');
 await page.reload({waitUntil:'domcontentloaded'});
 await expect(page.getByRole('tab',{name:'SwiftUI',exact:true})).toHaveAttribute('aria-selected','true');
 await expect(page.locator('#native-usage-panel pre')).toHaveText(data.button.swift.code);
 await page.getByRole('tab',{name:'Flutter',exact:true}).click();
 await page.getByRole('tab',{name:'Interactive web preview',exact:true}).click();
 await expect(page.getByRole('tab',{name:'Interactive web preview',exact:true})).toHaveAttribute('aria-selected','true');
 await expect(page.locator('#native-preview-panel video')).toHaveCount(0);

 await page.locator('[data-name="button"]').getByRole('button',{name:'Click me'}).waitFor();
 await page.locator('[data-name="button"]').getByRole('button',{name:'Click me'}).click();
 await expect(page.locator('.span-web-demo').getByRole('status')).toHaveText('Pressed 1 time');
 await page.locator('.span-web-demo').getByRole('button',{name:'Click me'}).press('Enter');
 await expect(page.locator('.span-web-demo').getByRole('status')).toHaveText('Pressed 2 times');
 assert.equal(await page.locator('iframe').count(),0);
 await page.getByRole('tab',{name:'SwiftUI'}).click();
 assert.match(await page.locator('pre').innerText(),/import SpanUI/);
 await page.getByRole('tab',{name:'Kotlin'}).click();
 assert.match(await page.locator('pre').innerText(),/import dev.span.ui/);
 await page.getByRole('button',{name:'Copy code'}).click();
 await page.waitForFunction(()=>document.querySelector('[aria-label="Copy code"]')?.textContent==='Copied');
 assert.match(await page.evaluate(()=>navigator.clipboard.readText()),/SpanButton/);
 if(!process.env.SPAN_SKIP_THUMBNAILS) await page.screenshot({path:'test-output/docs-component.png',fullPage:true});

 // Interact with the real React example, not the static thumbnail or displayed native code.
 const openDemo = async id => {
   await page.goto('http://127.0.0.1:8766/?component='+id,{waitUntil:'domcontentloaded'});
   await page.getByRole('tab',{name:'Interactive web preview',exact:true}).click();
   const demo=page.locator('.span-web-demo');
   await expect(demo).toBeVisible();
   return demo;
 };
 const failures=[];
 const runCase=async(name, action)=>{try{await action();console.log('PASS interaction:',name);}catch(error){failures.push(name+': '+String(error));console.error('FAIL interaction:',name,String(error));}};
 await runCase('switch',async()=>{
   const demo = await openDemo('switch');
    await demo.locator('[data-slot="switch-control"]').click();
    await expect(demo.getByRole('status')).toHaveText('Notifications on');
    await demo.locator('[data-slot="switch-control"]').click();
    await expect(demo.getByRole('status')).toHaveText('Notifications off');
 });
 await runCase('control-field',async()=>{
   const demo=await openDemo('control-field');
    await demo.locator('[data-slot="switch-control"]').click();
    await expect(demo.getByRole('status')).toHaveText('Notifications on');
 });
 await runCase('checkbox',async()=>{
   const demo=await openDemo('checkbox');
    await demo.locator('[data-slot="checkbox-control"]').click();
    await expect(demo.getByRole('status')).toHaveText('Terms accepted');
 });
 await runCase('close-button',async()=>{
   const demo=await openDemo('close-button');
    await demo.getByRole('button',{name:'Dismiss message'}).click();
    await expect(demo.getByRole('status')).toHaveText('Message dismissed');
    await demo.getByRole('button',{name:'Restore message'}).click();
    await expect(demo.getByRole('status')).toHaveText('Message visible');
 });
 await runCase('link-button',async()=>{
   const demo=await openDemo('link-button');
    await demo.getByRole('link',{name:'Call to action'}).click();
    await expect(demo.getByRole('status')).toHaveText('Link activated');
 });
 await runCase('card',async()=>{
   const demo=await openDemo('card');
    await demo.getByRole('link',{name:'Open Creator Hub demo'}).click();
    await expect(demo.getByRole('status')).toHaveText('Creator Hub demo opened');
 });
 await runCase('input-otp',async()=>{
   const demo=await openDemo('input-otp');
    await demo.getByRole('textbox',{name:'Verification code'}).fill('123456');
    await expect(demo.getByRole('status')).toHaveText('Code complete (demo only)');
    await demo.getByRole('link',{name:'Resend'}).click();
    await expect(demo.getByRole('status')).toHaveText('Demo code reset 1 time');
 });
 await runCase('menu',async()=>{
   const demo=await openDemo('menu');
    await demo.getByRole('button',{name:'Menu'}).click();
    await page.getByRole('menuitem',{name:'Edit file'}).click();
    await expect(demo.getByRole('status')).toHaveText('Selected: edit file');
 });
 await runCase('sub-menu',async()=>{
   const demo=await openDemo('sub-menu');
    await demo.getByRole('button',{name:'Menu'}).click();
    await page.getByRole('menuitem',{name:'Other'}).hover();
    await page.getByRole('menuitem',{name:'WhatsApp'}).click();
    await expect(demo.getByRole('status')).toHaveText('Selected: whatsapp');
 });
 await runCase('alert',async()=>{
   const demo=await openDemo('alert');
    await demo.getByRole('button',{name:'Refresh',exact:true}).click();
    await expect(demo.getByText('Refresh complete (demo)',{exact:true})).toBeVisible();
    await demo.getByRole('button',{name:'Retry',exact:true}).click();
    await expect(demo.getByText('Retry complete (demo)',{exact:true})).toBeVisible();
    await demo.getByRole('button',{name:'Dismiss success alert'}).click();
    await expect(demo.getByText('Profile updated successfully')).toHaveCount(0);
    await demo.getByRole('button',{name:'Restore alert'}).click();
    await expect(demo.getByText('Profile updated successfully')).toBeVisible();
 });
 await runCase('select',async()=>{
   const demo=await openDemo('select');
    await demo.getByRole('button',{name:/State|Select one/}).click();
    await page.getByRole('option',{name:'California'}).click();
    await expect(demo.locator('[data-slot="select-value"]')).toHaveText('California');
 });
 await runCase('tabs',async()=>{
   const demo=await openDemo('tabs');
    await demo.getByRole('tab',{name:'Analytics'}).click();
    await expect(demo.getByText('Track your metrics and analyze performance data.')).toBeVisible();
 });
 await runCase('accordion',async()=>{
   const demo=await openDemo('accordion');
    const trigger=demo.getByRole('button',{name:'How do I place an order?'});
    await trigger.click();
    await expect(trigger).toHaveAttribute('aria-expanded','true');
    await expect(demo.getByText(/Browse our products/)).toBeVisible();
 });
 await runCase('slider',async()=>{
   const demo=await openDemo('slider');
    const slider=demo.getByRole('slider');
    const previous=await slider.getAttribute('aria-valuenow')??await slider.inputValue();
    await slider.press('ArrowRight');
    const current=await slider.getAttribute('aria-valuenow')??await slider.inputValue();
    assert.notEqual(current,previous,'slider arrow key changes value');
 });
 await runCase('radio-group',async()=>{
   const demo=await openDemo('radio-group');
    await demo.getByText('Basic Plan',{exact:true}).click();
    await expect(demo.getByRole('radio',{name:/Basic Plan/})).toBeChecked();
 });
 await runCase('list-group',async()=>{
   const demo=await openDemo('list-group');
    const fred=demo.getByRole('option',{name:/Fred/});
    await fred.click();
    await expect(fred).toHaveAttribute('aria-selected','true');
 });
 await runCase('dialog',async()=>{
   const demo=await openDemo('dialog');
    await demo.getByRole('button',{name:'Open Modal'}).click();
    await expect(page.getByRole('dialog')).toBeVisible();
    await page.getByRole('button',{name:'Continue'}).click();
    await expect(page.getByRole('dialog')).toHaveCount(0);
 });
 await runCase('bottom-sheet',async()=>{
   const demo=await openDemo('bottom-sheet');
    await demo.getByRole('button',{name:'Open Sheet'}).click();
    await expect(page.getByRole('dialog')).toBeVisible();
    await page.getByRole('button',{name:'Confirm'}).click();
    await expect(demo.getByRole('status')).toHaveText('Sheet confirmed');
 });
 await runCase('popover',async()=>{
   const demo=await openDemo('popover');
    await demo.getByRole('button',{name:'Click me'}).click();
    await expect(page.getByText('Popover Title',{exact:true})).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(page.getByText('Popover Title',{exact:true})).toHaveCount(0);
 });
 await runCase('toast',async()=>{
   const demo=await openDemo('toast');
    await demo.getByRole('button',{name:'Show toast'}).click();
    await expect(page.getByText('You have been invited to join a team')).toBeVisible();
 });
 await runCase('portal',async()=>{
   const demo=await openDemo('portal');
    await demo.getByRole('button',{name:'Show overlay'}).click();
    await expect(demo.getByText('Portal overlay')).toBeVisible();
    await demo.getByRole('button',{name:'Close'}).click();
    await expect(demo.getByText('Portal overlay')).toHaveCount(0);
 });
 await runCase('pressable-feedback',async()=>{
   const demo=await openDemo('pressable-feedback');
    await demo.getByRole('button',{name:'Press me'}).click();
    await expect(demo.getByRole('button',{name:'Pressed'})).toBeVisible();
 });
 await runCase('text-inputs',async()=>{
   for(const [id,placeholder] of [['input','Enter your name'],['input-group','name@email.com'],['text-field','Enter your email'],['text-area','Share a quick project update...'],['label','Enter your name'],['description','you@example.com']]){
      const demo=await openDemo(id);
      const field=demo.getByPlaceholder(placeholder);
      await field.fill('demo@example.com');
      await expect(field).toHaveValue('demo@example.com');
    }
 });
 await runCase('search-field',async()=>{
   const demo=await openDemo('search-field');
    const search=demo.getByPlaceholder('Search...');
    await search.fill('Span');
    await expect(search).toHaveValue('Span');
    await demo.getByRole('button',{name:/Clear/}).click();
    await expect(search).toHaveValue('');
 });
 await runCase('field-error',async()=>{
   const demo=await openDemo('field-error');
    await expect(demo.getByText('Username must be at least 3 characters')).toBeVisible();
    await demo.getByPlaceholder('Enter username').fill('demo');
    await expect(demo.getByText('Username must be at least 3 characters')).toHaveCount(0);
 });
 await runCase('tag-group',async()=>{
   const demo=await openDemo('tag-group');
   const travel=demo.getByRole('row',{name:'Travel'});
   await travel.click();
   await expect(travel).toHaveAttribute('aria-selected','true');
 });
 await runCase('scroll-shadow',async()=>{
   const demo=await openDemo('scroll-shadow');
   const scroller=demo.locator('[data-slot="scroll-shadow"]');
   const initial=await scroller.evaluate(el=>el.scrollTop);
   await scroller.hover();
   await page.mouse.wheel(0,400);
   await expect.poll(()=>scroller.evaluate(el=>el.scrollTop)).toBeGreaterThan(initial);
 });

 // Every motion family renders its own live reference and changes observable state via a real input or action.
 for(const id of motionIds) await runCase(id,async()=>{
   const demo=await openDemo(id);
   const reference=demo.locator('[data-motion-family]');
   await expect(reference).toBeVisible();
   const status=reference.locator('[data-motion-status]');
   await expect(status).toHaveText('Ready');
   const name=id.slice(7);
   if(name==='checkbox') {
     await reference.getByRole('checkbox',{name:'Accept terms'}).check();
     await expect(status).toHaveText('Accepted');
   } else if(name==='bouncy-accordion') {
     await reference.getByRole('button',{name:'What is Span?'}).click();
     await expect(status).toHaveText('Expanded: one');
   } else if(name==='expandable-control') {
     await reference.getByRole('button',{name:'Share'}).click();
     await expect(status).toHaveText('Expanded');
   } else if(name==='input') {
     await reference.getByPlaceholder('Enter email').fill('span@example.com');
     await expect(status).toContainText('Entered');
   } else if(name==='radio') {
     await reference.getByRole('radio',{name:'SwiftUI'}).click();
     await expect(status).toHaveText('Selected SwiftUI');
   } else if(name==='otp-input') {
     await reference.getByRole('textbox',{name:'Verification code'}).fill('123456');
     await expect(status).toHaveText('Code complete');
   } else if(name==='prompt-input') {
     await reference.getByRole('textbox',{name:'Ask anything'}).fill('Review motion');
     await reference.getByRole('button',{name:'Send',exact:true}).click();
     await expect(status).toHaveText('Prompt sent');
   } else if(name==='slide-button') {
     await reference.getByRole('slider',{name:'Slide to confirm'}).press('End');
     await expect(status).toHaveText('Confirmed');
   } else if(name==='menu') {
     await reference.getByRole('button',{name:'Open menu'}).click();
     await reference.getByRole('button',{name:'Edit'}).click();
     await expect(status).toHaveText('Selected Edit');
   } else if(name==='bottom-sheet'||name==='morphing-modal'||name==='image-viewer') {
     await reference.locator('[data-motion-action="true"]').first().click();
     await expect(reference.getByRole('dialog')).toBeVisible();
     await reference.getByRole('button',{name:'Close',exact:true}).click();
     await expect(status).toHaveText('Closed');
   } else if(name==='copy-button'||name==='code-block') {
     await reference.locator('[data-motion-action="true"]').first().click();
     await expect(status).toHaveText('Copied');
   } else {
     const primary=reference.locator('[data-motion-action="true"]').first();
     await expect(primary).toBeVisible();
     await primary.click();
     await expect(status).not.toHaveText('Ready');
   }
 });
 console.log('PASS: 62 motion families have interactive web references and all 186 native examples are source-backed.');
 await openDemo('motion-button');
 for(const [language,key,run] of [['Flutter','flutter','51953692902'],['SwiftUI','swift','51960355599'],['Kotlin','kotlin','51959705693']]) {
   await page.getByRole('tab',{name:language}).click();
   const exactRun=data['motion-button'][key].verification?.run??'https://github.com/rsmp15/span/actions/runs/'+run;
   await expect(page.getByRole('link',{name:'Verification run ↗',exact:true})).toHaveAttribute('href',exactRun);
 }
 console.log('PASS: all 186 motion snippet source pins and each final native verification link.');
 for(const c of expanded){
   await page.goto('http://127.0.0.1:8766/?component='+c.id,{waitUntil:'domcontentloaded'});
   await expect(page.getByRole('tab',{name:'Interactive web preview',exact:true})).toHaveCount(0);
   for(const [framework,key] of [['flutter','flutter'],['swiftui','swift'],['kotlin','kotlin']]){
     await page.getByRole('tab',{name:frameworkLabels[framework],exact:true}).click();
     const snippet=data[c.id][key];
     if(snippet){
       await expect(page.locator('#native-usage-panel pre')).toHaveText(snippet.code);
       await expect(page.getByRole('link',{name:'Verification run ↗',exact:true})).toHaveAttribute('href',snippet.verification.run);
       const md=await page.request.get('http://127.0.0.1:8766/docs/'+framework+'/'+c.id+'.md');
       assert.equal(md.status(),200);assert.match(await md.text(),/Verification scope/);
       const still=stillManifest.stills.find(s=>s.componentId===c.id&&s.framework===framework),video=chosen(framework,c.id);
       if(still&&!video){
        await expect(page.getByRole('tab',{name:'Native preview',exact:true})).toBeVisible();
        const img=page.locator('[data-native-still] [data-native-still-image]');
        await expect(img).toHaveAttribute('src','./native-stills/'+still.file);
        await expect.poll(()=>img.evaluate((el,width)=>el.complete&&el.naturalWidth===width,still.width)).toBe(true);
        await expect(page.locator('[data-native-still]')).toContainText('Native screenshot (still image)');
        await expect(page.locator('#native-preview-panel video')).toHaveCount(0);
       }
     }else{
       await expect(page.locator('#native-usage-panel')).toContainText('No verified source-backed example');
       await expect(page.getByRole('button',{name:'Copy code',exact:true})).toHaveCount(0);
       await expect(page.locator('#native-preview-panel video')).toHaveCount(0);
       await expect(page.getByRole('link',{name:'Download MD',exact:true})).toHaveCount(0);
     }
   }
   console.log('PASS verified native-only family/source availability:',c.id);
 }

 assert.deepEqual(failures,[], "One or more demo interactions failed");
 console.log('PASS: real pointer/keyboard interaction and observable state across button, controls, overlays, action menus, links, and input examples.');
 // Fresh source theme records never reuse legacy bytes, and only actual requested theme plays.
 if(freshVideos.length){
   const first=freshVideos.find(v=>v.theme==="light"&&freshVideos.some(x=>x.framework===v.framework&&x.componentId===v.componentId&&x.theme==="dark"))??freshVideos[0];
   await page.goto('http://127.0.0.1:8766/?component='+first.componentId+'&framework='+first.framework+'&theme=dark',{waitUntil:'domcontentloaded'});
   const themeTabs=page.getByRole("tablist",{name:"Recorded environment"});
   for(const theme of ["light","dark"]){
     const actual=freshVideos.find(x=>x.componentId===first.componentId&&x.framework===first.framework&&x.theme===theme);
     if(!actual)continue;
     await themeTabs.getByRole("tab",{name:theme==="light"?"Light":"Dark",exact:true}).click();
     const player=page.locator('#native-preview-panel video');await player.scrollIntoViewIfNeeded();
     await expect(player).toHaveAttribute("src","./native-videos/"+(actual.webm.purpose==="smaller"||!await player.evaluate(v=>Boolean(v.canPlayType('video/mp4; codecs="avc1.42E01E"')))?actual.webm.file:actual.file));
     await expect(page.locator("[data-recorded-theme-status]")).toContainText((theme==="light"?"Light":"Dark")+" — fresh recording");
     assert.equal(await page.locator("html").getAttribute("data-theme"),"dark","Recorded environment is independent from website theme");
     assert.equal(new URL(page.url()).searchParams.get("recordingTheme"),theme);
   }
   const missing=Object.keys(data).flatMap(id=>["flutter","kotlin","swiftui"].map(framework=>({id,framework}))).find(x=>!freshVideos.some(v=>v.componentId===x.id&&v.framework===x.framework&&v.theme==="dark")&&!nativeManifest.videos.some(v=>v.componentId===x.id&&v.framework===x.framework&&v.theme==="dark"));
   if(missing){await page.goto('http://127.0.0.1:8766/?component='+missing.id+'&framework='+missing.framework+'&recordingTheme=dark',{waitUntil:'domcontentloaded'});await expect(page.locator('[data-native-theme-unavailable]')).toBeVisible();await expect(page.locator('#native-preview-panel video')).toHaveCount(0);}
   await page.goto('http://127.0.0.1:8766/?components=1',{waitUntil:'domcontentloaded'});
 }
 // Validate actual available recordings only; no synthetic video is ever added for this test.
 // Reduced-motion must not autoplay/loop; explicit play must still be possible on real supported media.
 const mediaContext=await browser.newContext({viewport:{width:1280,height:900},reducedMotion:'reduce'});
 const mediaPage=await mediaContext.newPage();
 for(const clip of allMoving){
   await mediaPage.goto('http://127.0.0.1:8766/?component='+clip.componentId+'&recordingTheme='+(clip.themeRecapture?clip.theme:'legacy'),{waitUntil:'domcontentloaded'});
   await mediaPage.getByRole('tablist',{name:'Framework',exact:true}).getByRole('tab',{name:frameworkLabels[clip.framework],exact:true}).click();
   const player=mediaPage.locator('#native-preview-panel video');
   await expect(player).toBeVisible();
   await player.scrollIntoViewIfNeeded();
   await expect(player).toHaveAttribute('src','./native-videos/'+(clip.webm&&(clip.webm.purpose==='smaller'||!await player.evaluate(v=>Boolean(v.canPlayType('video/mp4; codecs="avc1.42E01E"'))))?clip.webm.file:clip.file));
   await expect.poll(()=>player.evaluate(video=>video.readyState),{timeout:15000}).toBeGreaterThanOrEqual(1);
   assert.equal(await player.evaluate(video=>video.muted&&video.paused&&!video.loop&&!video.controls),true);
   await expect(mediaPage.getByRole("slider",{name:"Seek recording",exact:true})).toBeVisible();
   const stage=mediaPage.locator(".native-landscape-stage"),phone=mediaPage.locator(".native-phone-frame"),content=phone.locator(".native-device-content");
   await expect(stage).toHaveAttribute("data-device-platform",clip.device.platform);
   const stageBox=await stage.boundingBox(),phoneBox=await phone.boundingBox();
   assert.ok(stageBox&&phoneBox&&phoneBox.width<stageBox.width&&phoneBox.height<=stageBox.height,"native portrait is contained by neutral landscape stage");
   const dimensions=await player.evaluate(video=>[video.videoWidth,video.videoHeight]);
   assert.deepEqual(dimensions,[clip.width,clip.height]);
   await expect(phone).toHaveAttribute("data-source-platform",clip.device.platform);
   await verifyProvidedBezel(mediaPage,phone,"desktop-detail-"+clip.framework+"-"+clip.componentId+(clip.themeRecapture?"-"+clip.theme:""),["button","checkbox"].includes(clip.componentId));
   if(clip.captureDetails?.nativeRawCompatibility){await expect(mediaPage.getByRole("link",{name:"Compatibility MP4 ↓",exact:true})).toHaveAttribute("href","./native-videos/"+clip.file);const raw=clip.captureDetails.nativeRawCompatibility;await expect(mediaPage.getByRole("link",{name:"Original native MOV ↓",exact:true})).toHaveAttribute("href","./native-videos/"+raw.sourceFile);const reply=await mediaPage.request.get("http://127.0.0.1:8766/native-videos/"+raw.sourceFile);assert.equal(reply.status(),200);assert.equal(createHash("sha256").update(await reply.body()).digest("hex"),raw.rawSha256);}
   if(clip.captureDetails?.supplementalStateStill){const still=clip.captureDetails.supplementalStateStill;const evidence=mediaPage.locator("details").filter({has:mediaPage.getByText("Captured state and evidence",{exact:true})});await evidence.locator("summary").click();await expect(evidence).toContainText("Not recorded in the moving preview");const link=evidence.getByRole("link",{name:"Original cleared-state screenshot ↓",exact:true});await expect(link).toHaveAttribute("href","./native-videos/"+still.file);const response=await mediaPage.request.get("http://127.0.0.1:8766/native-videos/"+still.file);assert.equal(response.status(),200);assert.equal(createHash("sha256").update(await response.body()).digest("hex"),still.sha256);await evidence.locator("summary").click();}
   if(!process.env.SPAN_SKIP_THUMBNAILS&&["button","checkbox","motion-add-to-cart"].includes(clip.componentId))await stage.screenshot({path:"test-output/native-"+clip.framework+"-"+clip.componentId+".png"});
   if(clip.componentId==="checkbox"){
     const opts=mediaPage.getByRole("button",{name:"Show browser controls",exact:true});
     await opts.click();await expect.poll(()=>player.evaluate(v=>v.controls)).toBe(true);
     await mediaPage.getByRole("button",{name:"Hide browser controls",exact:true}).click();await expect.poll(()=>player.evaluate(v=>v.controls)).toBe(false);
     const original=mediaPage.getByRole("link",{name:clip.captureDetails?.nativeRawCompatibility?"Compatibility MP4 ↓":"Original MP4 ↓",exact:true});await expect(original).toHaveAttribute("href","./native-videos/"+clip.file);
     const rangeResponse=await mediaPage.request.get("http://127.0.0.1:8766/native-videos/"+clip.file,{headers:{Range:"bytes=0-31"}});
     assert.equal(rangeResponse.status(),206);assert.equal((await rangeResponse.body()).length,32);
     const baseContent=await content.boundingBox();
     const focus=mediaPage.getByRole("button",{name:"Focus component",exact:true});
     await focus.click();await expect(focus).toHaveAttribute("aria-pressed","true");
     await expect(stage).toHaveAttribute("data-focus","true");
     const zoomed=await content.boundingBox(),fixedFrame=await phone.boundingBox();assert.ok(zoomed&&baseContent&&zoomed.width>baseContent.width*1.4,"Actual native pixels magnified within presentation aperture");assert.ok(fixedFrame&&Math.abs(fixedFrame.width-phoneBox.width)<1.1,"Provided hardware remains fully visible when focused");
     assert.equal(await stage.evaluate(el=>getComputedStyle(el).overflow),"hidden");
     assert.equal(await content.evaluate(el=>getComputedStyle(el).transitionDuration),"0s");
     if(!process.env.SPAN_SKIP_THUMBNAILS)await stage.screenshot({path:"test-output/native-"+clip.framework+"-checkbox-focus.png"});
     await focus.click();await expect(focus).toHaveAttribute("aria-pressed","false");
   }
   const playButton=mediaPage.getByRole('button',{name:'Play recording',exact:true});
   if(clip.componentId==="checkbox")await playButton.press("Enter");else await playButton.click();
   await expect.poll(()=>player.evaluate(video=>video.currentTime),{timeout:10000}).toBeGreaterThan(0);
   const pauseButton=mediaPage.getByRole('button',{name:'Pause recording',exact:true});
   if(clip.componentId==="checkbox")await pauseButton.press("Enter");else await pauseButton.click();
   await expect.poll(()=>player.evaluate(video=>video.paused)).toBe(true);
   if(clip.componentId==="checkbox"){
     const seek=mediaPage.getByRole("slider",{name:"Seek recording",exact:true});
     await expect(seek).toBeEnabled();
     await seek.press("Home");
     await expect.poll(()=>player.evaluate(v=>v.paused&&!v.seeking&&v.currentTime<.12)).toBe(true);
     await seek.press("ArrowRight");
     await expect.poll(()=>player.evaluate(v=>v.paused&&!v.seeking&&v.currentTime>.05&&v.currentTime<.3)).toBe(true);
   }
   const key=clip.framework==='swiftui'?'swift':clip.framework;
   await expect(mediaPage.locator('#native-usage-panel pre')).toHaveText(data[clip.componentId][key].code);
   console.log('PASS actual native video playback:',clip.framework,clip.componentId);
 }
 await mediaContext.close();
 // Actual source hash-verified illustrative pointer test (no fake native gesture or altered MP4).
 const guided=await browser.newContext({viewport:{width:1280,height:900},reducedMotion:'no-preference'});
 const gp=await guided.newPage();
 for(const event of presentationEvents){
  const clip=nativeManifest.videos.find(v=>v.componentId===event.componentId&&v.framework===event.framework);
  assert.equal(clip?.sha256,event.sourceSha256,event.componentId);
  assert.ok(event.x>0&&event.x<1&&event.y>0&&event.y<1&&event.responseMs<clip.durationMs);
  await gp.goto('http://127.0.0.1:8766/?component='+event.componentId+'&framework='+event.framework+'&recordingTheme=legacy',{waitUntil:'networkidle'});
  const stage=gp.locator('.native-landscape-stage'),video=gp.locator('#native-preview-panel video');
  await video.scrollIntoViewIfNeeded();await expect(stage).toHaveAttribute('data-native-presentation','true');
  await expect.poll(()=>video.evaluate(v=>v.readyState)).toBeGreaterThanOrEqual(1);
  // Exercise genuine sequential playback at the observed native response timestamp.
  // Static test HTTP servers may not support media Range requests; direct paused seeks
  // can snap to zero even though ordinary decoded playback is correct. Sample the actual
  // media clock, pointer and focus together without an invented clock or synthetic frames.
  await expect(gp.getByRole("button",{name:"Pause recording",exact:true})).toBeVisible();
  const observed=await stage.evaluate((el,event)=>new Promise((resolve,reject)=>{
    const media=el.querySelector("video"),pointer=el.querySelector(".native-presentation-pointer");
    const started=performance.now();let last;
    const sample=()=>{
      const style=getComputedStyle(el),time=media.currentTime*1000;
      const scale=Number(style.getPropertyValue("--native-presentation-scale"));
      const opacity=pointer?Number(getComputedStyle(pointer).opacity):0;
      const x=parseFloat(style.getPropertyValue("--native-presentation-x"))/100;
      const y=parseFloat(style.getPropertyValue("--native-presentation-y"))/100;
      last={time,scale,opacity,x,y,hasPointer:Boolean(pointer),paused:media.paused,seeking:media.seeking,duration:media.duration,readyState:media.readyState,source:media.currentSrc};
      const markerCorrect=event.nativeMarker?!pointer:Boolean(pointer)&&opacity>.1;
      if(time>=event.responseMs-(event.nativeMarker?15:100)&&time<=event.responseMs+220&&scale>1.3&&markerCorrect&&Math.abs(x-event.x)<.11&&Math.abs(y-event.y)<.11&&!media.paused){
        // Hold actual decoded frame straight from the player's media clock for the screenshot.
        media.pause();resolve(last);return;
      }
      if(performance.now()-started>15000){reject(Error("Guided motion did not follow real playback: "+JSON.stringify(last)));return;}
      requestAnimationFrame(sample);
    };
    sample();
  }),event);
  assert.ok(observed.scale>1.3&&(event.nativeMarker?!observed.hasPointer:observed.opacity>.1)&&Math.abs(observed.time-event.responseMs)<=220);
  await expect(stage).toHaveAttribute("data-native-presentation","true");
  if(event.nativeMarker)await expect(gp.locator('.native-presentation-pointer')).toHaveCount(0);
  else {const pointer=gp.locator(".native-presentation-pointer");await expect(pointer).toBeVisible();const css=await pointer.evaluate(el=>{const c=getComputedStyle(el);return {background:c.backgroundColor,border:c.borderTopWidth,shadow:c.boxShadow,radius:c.borderRadius,children:el.children.length};});assert.deepEqual(css,{background:"rgba(128, 128, 128, 0.42)",border:"0px",shadow:"none",radius:"50%",children:0},"Single plain translucent neutral-grey illustrative circle");const marker=await pointer.boundingBox();assert.ok(marker&&marker.width>=13.5&&marker.width<=18.7,"Plain pointer remains subtle, not enlarged by native content zoom");}
  await verifyProvidedBezel(gp,stage.locator(".native-phone-frame"),"desktop-guided-"+event.framework+"-"+event.componentId,["button","checkbox"].includes(event.componentId));
  console.log("Actual guided response frame",event.framework,event.componentId,observed.time,observed.scale,observed.x,observed.y,event.nativeMarker?"native marker preserved":"illustrative pointer");
  if(!process.env.SPAN_SKIP_THUMBNAILS)await stage.screenshot({path:'test-output/guided-'+event.framework+'-'+event.componentId+'.png'});
  await gp.getByRole('button',{name:'Hide guided motion'}).click();await expect(stage).toHaveAttribute('data-native-presentation','false');
  await expect(gp.locator('.native-presentation-pointer')).toBeHidden();
  await gp.getByRole('button',{name:'Show guided motion'}).click();
  await gp.emulateMedia({reducedMotion:'reduce'});await expect(stage).toHaveAttribute('data-native-presentation','false');
  await expect(gp.locator('.native-presentation-pointer')).toBeHidden();
  await gp.emulateMedia({reducedMotion:'no-preference'});
  console.log('PASS illustrative guided motion from verified native response:',event.framework,event.componentId);
 }
 for(const clip of freshVideos.filter(v=>v.themeRecapture?.actualInputAnchors?.length)){
  await gp.goto('http://127.0.0.1:8766/?component='+clip.componentId+'&framework='+clip.framework+'&recordingTheme='+clip.theme,{waitUntil:'networkidle'});
  const stage=gp.locator('.native-landscape-stage'),video=gp.locator('#native-preview-panel video');await video.scrollIntoViewIfNeeded();
  await expect(stage).toHaveAttribute('data-native-presentation','true');
  await expect(gp.getByRole("button",{name:"Pause recording",exact:true})).toBeVisible();
  for(const anchor of clip.themeRecapture.actualInputAnchors){
   const observed=await stage.evaluate((el,a)=>new Promise((resolve,reject)=>{
    const media=el.querySelector("video"),pointer=el.querySelector(".native-presentation-pointer"),started=performance.now();
    const sample=()=>{const time=media.currentTime,style=getComputedStyle(el),opacity=Number(getComputedStyle(pointer).opacity),x=parseFloat(style.getPropertyValue("--native-presentation-x"))/100,y=parseFloat(style.getPropertyValue("--native-presentation-y"))/100;
     if(time>=a.atSeconds-.1&&time<=a.atSeconds+.22&&opacity>.1&&Math.abs(x-a.devicePointPx[0]/a.deviceSizePx[0])<.11&&Math.abs(y-a.devicePointPx[1]/a.deviceSizePx[1])<.11&&!media.paused){resolve({time,opacity,x,y});return;}
     if(performance.now()-started>15000){reject(Error("Native clock anchor missing "+JSON.stringify({time,x,y,opacity,a})));return;}requestAnimationFrame(sample);};sample();}),anchor);
   assert.ok(Math.abs(observed.time-anchor.atSeconds)<=.22);
   const style=await stage.locator(".native-presentation-pointer").evaluate(el=>{const s=getComputedStyle(el);return [s.backgroundColor,s.borderTopWidth,s.boxShadow,el.childElementCount]});assert.deepEqual(style,["rgba(128, 128, 128, 0.42)","0px","none",0]);const marker=await stage.locator(".native-presentation-pointer").boundingBox();assert.ok(marker&&marker.width>=13.5&&marker.width<=18.7);
  }
 }
 await guided.close();
 console.log('PASS: '+nativeManifest.videos.length+' real recording playback tests; unavailable framework footage falls back honestly; native/video and source tabs stay in sync.');
 assert.deepEqual(pageErrors,[]);
 const mobile=await browser.newPage({viewport:{width:390,height:844}});
 await mobile.goto('http://127.0.0.1:8766/',{waitUntil:'networkidle'});
 await mobile.getByRole('button',{name:'Open menu'}).click();
 await mobile.getByRole('button',{name:'Close menu'}).waitFor();
 if(!process.env.SPAN_SKIP_THUMBNAILS) await mobile.screenshot({path:'test-output/docs-mobile.png'});
 await mobile.close();
 // Verify complete production-style documentation, clipboard, downloaded files and real mobile viewports.
 for(const width of [320,390,430]){
  const c=await browser.newContext({viewport:{width,height:844},isMobile:true,hasTouch:true,permissions:['clipboard-read','clipboard-write'],acceptDownloads:true,reducedMotion:'reduce'});
  const p=await c.newPage();
  const noOverflow=async()=>assert.ok(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),"horizontal viewport overflow at "+width);
  await p.goto('http://127.0.0.1:8766/',{waitUntil:'networkidle'});
  await expect(p.getByText('Build once in spirit. Native by design.')).toBeVisible();await noOverflow();
  const card=p.locator('#nd-page a[href^="?component=button"]').first();await card.scrollIntoViewIfNeeded();await expect(card.locator(".native-thumbnail-phone")).toHaveAttribute("data-source-platform","android");await verifyProvidedBezel(p,card.locator(".native-thumbnail-phone"),"mobile-"+width+"-default-flutter-gallery",true);
  await p.getByRole('button',{name:'Open menu'}).click();await expect(p.getByRole('button',{name:'Close menu'})).toBeVisible();
  await p.locator('aside').getByRole('link',{name:'Flutter',exact:true}).click();await expect(p.getByRole('heading',{name:'Getting started with Flutter'})).toBeVisible();await noOverflow();
  await p.goto('http://127.0.0.1:8766/?component=checkbox&framework=swiftui',{waitUntil:'networkidle'});
  await expect(p.getByRole('tab',{name:'SwiftUI',exact:true})).toHaveAttribute('aria-selected','true');
  const video=p.locator('#native-preview-panel video');await video.scrollIntoViewIfNeeded();
  await expect(video).toBeVisible();await expect(p.locator('.native-device-bezel')).toBeVisible();
  await expect.poll(()=>video.evaluate(v=>!v.controls)).toBe(true);await expect(p.getByRole('slider',{name:'Seek recording'})).toBeVisible();
  await expect.poll(()=>p.locator('.native-device-bezel').evaluate(img=>img.complete&&img.naturalWidth===1350)).toBe(true);
  await verifyProvidedBezel(p,p.locator('.native-phone-frame'),'mobile-'+width+'-swiftui-detail',true);
  await noOverflow();
  await p.getByRole('button',{name:'Copy code',exact:true}).click();
  await expect.poll(()=>p.evaluate(()=>navigator.clipboard.readText())).toBe(data.checkbox.swift.code);
  await p.getByRole('button',{name:'Copy prompt',exact:true}).click();
  await expect.poll(()=>p.evaluate(()=>navigator.clipboard.readText())).toContain('SwiftUI');
  await p.getByRole('button',{name:'More document actions'}).click();await p.getByRole('button',{name:'Copy Markdown',exact:true}).click();
  await expect.poll(()=>p.evaluate(()=>navigator.clipboard.readText())).toContain('Span');
  const downloaded=p.waitForEvent('download');await p.getByRole('link',{name:'Download MD',exact:true}).click();assert.match((await downloaded).suggestedFilename(),/checkbox\.md$/);
  await p.getByRole('button',{name:'Focus component',exact:true}).click();await expect(p.locator('.native-landscape-stage')).toHaveAttribute('data-focus','true');await noOverflow();
  await verifyFocusedViewport(p,p.locator('.native-phone-frame'),'mobile-'+width+'-swiftui-focused');
  await verifyProvidedBezel(p,p.locator('.native-phone-frame'),'mobile-'+width+'-swiftui-focused',true);
  if(!process.env.SPAN_SKIP_THUMBNAILS)await p.screenshot({path:'test-output/mobile-'+width+'-native-focus.png'});
  await p.getByRole('button',{name:'Focus component',exact:true}).click();
  await p.getByRole('tab',{name:'Kotlin',exact:true}).click();await expect(p.locator('#native-usage-panel pre')).toHaveText(data.checkbox.kotlin.code);
  await expect(p.locator(".native-phone-frame")).toHaveAttribute("data-source-platform","android");await verifyProvidedBezel(p,p.locator(".native-phone-frame"),"mobile-"+width+"-kotlin-detail",true);
  if(width===390){const toggle=p.getByRole("button",{name:"Provided phone bezel",exact:true});await toggle.click();await expect(p.locator(".native-phone-frame")).toHaveAttribute("data-presentation-frame","unframed");await expect(p.locator(".native-device-bezel")).toHaveCount(0);await toggle.click();await verifyProvidedBezel(p,p.locator(".native-phone-frame"),"mobile-"+width+"-kotlin-frame-restored",true);}
  await p.getByRole('button',{name:'Search catalog'}).click();await expect(p.locator('input[aria-label="Search components"]')).toBeFocused();await p.locator('input[aria-label="Search components"]').fill('button');await expect(p.locator('#nd-page a[href="?component=button"]')).toBeVisible();
  for(const guide of ['flutter','swiftui','kotlin','implementation','performance','mcp','licenses']){await p.goto('http://127.0.0.1:8766/?guide='+guide,{waitUntil:'domcontentloaded'});await expect(p.locator('#nd-page h1')).toBeVisible();if(guide==="implementation"){await expect(p.locator("[data-native-coverage]")).toBeVisible();await expect(p.locator("[data-native-coverage]")).toContainText(nativeCoverage.totals.sourceBacked+" distinct framework/source pairs");}if(guide==="performance"){await expect(p.locator("[data-media-manifest-stats]")).toBeVisible();await expect(p.locator("[data-native-still-delivery]")).toBeVisible();await expect(p.locator("[data-current-native-benchmark]")).toBeVisible();await expect(p.locator("[data-current-native-benchmark]")).toContainText(currentBenchmarkMeta.evidenceSha256);}if(guide==="flutter"){await expect(p.getByRole("heading",{name:"Flutter Glass: renderer-specific setup"})).toBeVisible();await expect(p.getByRole("heading",{name:"Separate newer combined package"})).toBeVisible();}if(guide==="swiftui"){await expect(p.getByRole("heading",{name:"SwiftUI: native system Liquid Glass"})).toBeVisible();}if(guide==="kotlin"){await expect(p.getByRole("heading",{name:"Separate latest combined Kotlin source"})).toBeVisible();}await noOverflow();}
  for(const file of ['native-coverage.json','native-coverage.schema.json','native-videos/format-benchmark-current-meta.json','native-videos/format-benchmark-current-meta.schema.json','docs/licenses/fluid-glass-APACHE.txt','docs/licenses/fluid-glass-NOTICE.txt','docs/licenses/fluid-glass-third-party.md','docs/licenses/flutter-ui-BSD.txt','docs/flutter/glass-button.md','docs/flutter/glass-search-bar.md','docs/swiftui/glass-button.md','docs/swiftui/glass-search-bar.md','LICENSE','NOTICE','THIRD_PARTY_NOTICES.txt','MOTION-LICENSE','llms.txt','llms-full.txt','llms-components.txt','llms-patterns.txt','DESIGN.md','mcp/span-mcp.zip','docs/flutter/checkbox.md','docs/swiftui/checkbox.md','docs/kotlin/checkbox.md','docs/performance.md','native-videos/format-benchmark-reviewed.json','native-videos/format-benchmark-reviewed-revised.json','native-videos/format-benchmark-reviewed-kotlin8.json','native-videos/format-benchmark-reviewed-kotlin8-meta.json','native-videos/partition-stats.json','native-stills/manifest.json','native-stills/manifest.schema.json','native-stills/thumbnail-stats.json']){const response=await p.request.get('http://127.0.0.1:8766/'+file);assert.equal(response.status(),200,file);assert.ok((await response.body()).length>100,file);}
  await c.close();console.log('PASS: real mobile '+width+'px navigation, clipboard, framework tabs, bezel, focus, search, Markdown and developer downloads.');
 }
 console.log('PASS: '+Object.values(data).reduce((n,v)=>n+Object.keys(v).length,0)+' available source references; '+catalogMetadata.length+' overview cards; search; native tabs; clipboard; live React example and no iframe; mobile menu.');
}finally{await browser.close();}
