import {chromium,expect} from '@playwright/test';
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
const root='http://127.0.0.1:8766',bezelSha="58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16";
assert.equal(createHash("sha256").update(await readFile(new URL("../public/frames/user-iphone-bezel.png",import.meta.url))).digest("hex"),bezelSha);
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
   if(left<0||top<0||right>vw||bottom>vh)throw Error("Complete actual bezel must be in visible viewport for pixel comparison");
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
}

const browser=await chromium.launch({headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});const rows=[];
try{
 for(const width of [320,390,430])for(const reducedMotion of ['reduce','no-preference']){
  const ctx=await browser.newContext({viewport:{width,height:844},isMobile:true,hasTouch:true,reducedMotion}),p=await ctx.newPage();
  await p.goto(root+'/?component=checkbox&framework=swiftui',{waitUntil:'domcontentloaded'});
  const player=p.locator('#native-preview-panel video'),stage=p.locator('.native-landscape-stage'),phone=p.locator('.native-phone-frame'),focus=p.getByRole('button',{name:'Focus component',exact:true});
  await stage.evaluate(el=>el.scrollIntoView({block:'center',behavior:'instant'}));await expect(phone).toHaveAttribute('data-source-platform','ios');
  await expect.poll(()=>player.evaluate(v=>v.readyState)).toBeGreaterThanOrEqual(1);
  await verifyProvidedBezel(p,phone,'focus-review-'+width+'-'+reducedMotion+'-normal',true);
  // Reproduce the actual user scroll: the focus control is below the phone and may become visible while the phone top is under sticky navigation.
  await focus.evaluate(el=>{el.scrollIntoView({block:'center',behavior:'instant'});window.scrollBy({top:Math.min(180,innerHeight*.2),behavior:'instant'});});
  const preClick=await phone.evaluate(el=>{const r=el.getBoundingClientRect(),h=document.querySelector('#nd-subnav')?.getBoundingClientRect();return {phoneTop:r.top,phoneBottom:r.bottom,headerBottom:h?.bottom??0};});
  if(width===320)assert(preClick.phoneTop<preClick.headerBottom,'Reproduce user-scrolled control with phone top obscured before focus');
  await focus.click();await expect(stage).toHaveAttribute('data-focus','true');await expect.poll(()=>phone.evaluate(el=>new DOMMatrixReadOnly(getComputedStyle(el).transform).a)).toBeCloseTo(1.42,2);
  const postFocus=await verifyFocusedViewport(p,phone,'focus-review-'+width+'-'+reducedMotion);
  await verifyProvidedBezel(p,phone,'focus-review-'+width+'-'+reducedMotion+'-focused',true);
  await p.screenshot({path:'test-output/mobile-focus-'+width+'-'+reducedMotion+'-actual-viewport.png'});
  assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),true);
  rows.push({width,reducedMotion,preClick,postFocus});await ctx.close();
 }
 await writeFile('test-output/mobile-focus-proof.json',JSON.stringify({bezelSha256:bezelSha,rows},null,2)+'\n');console.log('PASS actual 320/390/430 normal/reduced focused viewport and opaque hardware raster');
}finally{await browser.close();}
