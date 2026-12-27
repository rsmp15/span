import {chromium,expect} from '@playwright/test';
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
const root='http://127.0.0.1:8766',manifest=JSON.parse(await readFile(new URL('../public/native-videos/manifest.json',import.meta.url),'utf8')),fresh=manifest.themeVideos??[],snippets=JSON.parse(await readFile(new URL('../src/snippets.json',import.meta.url),'utf8'));
const sha=b=>createHash('sha256').update(b).digest('hex'),sourceKey=v=>v.framework+"/"+v.componentId+"/"+v.theme,labels={flutter:"Flutter",kotlin:"Kotlin",swiftui:"SwiftUI"};
assert(fresh.length>=20&&new Set(fresh.map(sourceKey)).size===fresh.length);
assert(fresh.every(v=>v.themeRecapture?.campaign==="native-dual-theme-rerecord-2026-12-27"&&!manifest.videos.some(old=>old.sha256===v.sha256)));
const coverage=JSON.parse(await readFile(new URL('../public/native-coverage.json',import.meta.url),'utf8'));
const both=new Set(fresh.filter(v=>fresh.some(w=>w.framework===v.framework&&w.componentId===v.componentId&&w.theme!==v.theme)).map(v=>v.framework+"/"+v.componentId));
assert.equal(coverage.totals.freshThemeRecordings,fresh.length);assert.equal(coverage.totals.freshBothThemePairs,both.size);assert.equal(coverage.totals.legacyPrimaryRecordingPairs,manifest.videos.length);
await mkdir('test-output',{recursive:true});
const browser=await chromium.launch({channel:'chrome',headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
const results=[];
try{
 for(const width of [1280,390]){
  const context=await browser.newContext({viewport:{width,height:900},reducedMotion:'reduce'}),p=await context.newPage();
  await p.goto(root+'/?theme=dark',{waitUntil:'domcontentloaded'});await expect(p.locator('#native-thumbnail-theme')).toBeVisible();
  const checkbox=fresh.find(v=>v.framework==="flutter"&&v.componentId==="checkbox"&&v.theme==="dark");
  assert(checkbox);
  await p.locator('input[aria-label="Search components"]').fill('checkbox');
  await p.locator('#native-thumbnail-theme').selectOption('dark');
  const card=p.locator('#nd-page a[href^="?component=checkbox"]').first();await card.scrollIntoViewIfNeeded();
  await expect(card.locator('[data-native-thumbnail=poster]')).toHaveAttribute('src','./native-videos/'+checkbox.thumbnail.poster.file);
  await expect(card.locator('[data-owner-supplied-bezel]')).toHaveAttribute('src','./frames/user-iphone-bezel.png');
  await expect(card).toContainText("Dark capture · fresh");
  await p.screenshot({path:'test-output/theme-'+width+'-gallery-dark.png'});
  const light=fresh.find(v=>v.framework==="flutter"&&v.componentId==="checkbox"&&v.theme==="light");
  await p.locator('#native-thumbnail-theme').selectOption('light');await expect(card.locator('[data-native-thumbnail=poster]')).toHaveAttribute('src','./native-videos/'+light.thumbnail.poster.file);
  await p.screenshot({path:'test-output/theme-'+width+'-gallery-light.png'});
  await p.goto(root+'/?component=checkbox&framework=flutter&theme=dark',{waitUntil:'domcontentloaded'});
  const tabs=p.getByRole('tablist',{name:'Recorded environment'});await expect(tabs).toBeVisible();
  for(const theme of ['light','dark','legacy']){
   await tabs.getByRole('tab',{name:theme==="light"?"Light":theme==="dark"?"Dark":"Legacy source",exact:true}).click();
   const expected=theme==="legacy"?manifest.videos.find(v=>v.framework==="flutter"&&v.componentId==="checkbox"):fresh.find(v=>v.framework==="flutter"&&v.componentId==="checkbox"&&v.theme===theme);
   const player=p.locator('#native-preview-panel video');await expect(player).toBeVisible();await player.scrollIntoViewIfNeeded();
   const source=await player.evaluate(v=>Boolean(v.canPlayType('video/mp4; codecs="avc1.42E01E"')));
   await expect(player).toHaveAttribute('src','./native-videos/'+(expected.webm&&(expected.webm.purpose==='smaller'||!source)?expected.webm.file:expected.file));
   await expect.poll(()=>player.evaluate(v=>v.readyState)).toBeGreaterThanOrEqual(2);
   assert.equal(await player.evaluate(v=>getComputedStyle(v).filter),"none");
   assert.equal(await p.locator('html').getAttribute('data-theme'),'dark');
   assert.equal(new URL(p.url()).searchParams.get('recordingTheme'),theme);
   await p.screenshot({path:'test-output/theme-'+width+'-detail-'+theme+'.png'});
  }
  const missing=Object.keys(snippets).find(id=>snippets[id].flutter&&!fresh.some(v=>v.framework==="flutter"&&v.componentId===id&&v.theme==="dark")&&!manifest.videos.some(v=>v.framework==="flutter"&&v.componentId===id&&v.theme==="dark"));
  assert(missing);
  await p.goto(root+'/?component='+missing+'&framework=flutter&recordingTheme=dark',{waitUntil:'domcontentloaded'});await expect(p.locator('[data-native-theme-unavailable]')).toBeVisible();await expect(p.locator('#native-preview-panel video')).toHaveCount(0);
  await p.screenshot({path:'test-output/theme-'+width+'-dark-pending.png'});assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),true);
  await p.goto(root+'/?guide=implementation',{waitUntil:'domcontentloaded'});await expect(p.locator('[data-fresh-theme-coverage]')).toBeVisible();
  await context.close();
 }
 const ctx=await browser.newContext({viewport:{width:1280,height:900},reducedMotion:'no-preference'}),p=await ctx.newPage();
 for(const v of fresh){
  await p.goto(root+'/?component='+v.componentId+'&framework='+v.framework+'&recordingTheme='+v.theme,{waitUntil:'networkidle'});
  const player=p.locator('#native-preview-panel video'),stage=p.locator('.native-landscape-stage');await expect(player).toBeVisible();await player.scrollIntoViewIfNeeded();
  await expect(p.locator('[data-fresh-theme-evidence]')).toBeVisible();
  await expect(p.getByRole('link',{name:'Actual capture implementation ↗'})).toHaveAttribute('href',v.themeRecapture.implementationSourceUrl);
  await expect(p.getByRole('link',{name:'Actual capture example source ↗'})).toHaveAttribute('href',v.themeRecapture.exampleSourceUrl);
  await expect(p.getByRole('link',{name:v.captureDetails?.nativeRawCompatibility?'Compatibility MP4 ↓':'Original MP4 ↓',exact:true})).toHaveAttribute('href','./native-videos/'+v.file);
  if(v.captureDetails?.nativeRawCompatibility){const raw=v.captureDetails.nativeRawCompatibility;await expect(p.getByRole('link',{name:'Original native MOV ↓',exact:true})).toHaveAttribute('href','./native-videos/'+raw.sourceFile);const original=await p.request.get(root+'/native-videos/'+raw.sourceFile);assert.equal(sha(await original.body()),raw.rawSha256);}
  const response=await p.request.get(root+'/native-videos/'+v.file);assert.equal(sha(await response.body()),v.sha256);
  const webm=await p.request.get(root+'/native-videos/'+v.webm.file);assert.equal(sha(await webm.body()),v.webm.sha256);
  const dimensions=await player.evaluate(async v=>{if(v.readyState<2)await new Promise((ok,no)=>{const timer=setTimeout(()=>no(Error('video metadata timeout')),10000);v.addEventListener('loadeddata',()=>{clearTimeout(timer);ok()},{once:true})});return [v.videoWidth,v.videoHeight,v.duration,getComputedStyle(v).filter]});
  assert.deepEqual(dimensions.slice(0,2),[v.width,v.height]);assert(Math.abs(dimensions[2]*1000-v.durationMs)<=2&&dimensions[3]==='none');
  const code=snippets[v.componentId][v.framework==="swiftui"?"swift":v.framework];await expect(p.locator('#native-usage-panel pre')).toHaveText(code.code);
  const receipts=v.themeRecapture.actualInputAnchors??[];const observed=[];
  if(receipts.length){
   await expect(stage).toHaveAttribute('data-native-presentation','true');
   await expect(p.getByRole('button',{name:'Pause recording',exact:true})).toBeVisible();
   for(const a of receipts){
    const o=await stage.evaluate((el,a)=>new Promise((resolve,reject)=>{
      const video=el.querySelector('video'),pointer=el.querySelector('.native-presentation-pointer'),start=performance.now();
      const sample=()=>{const t=video.currentTime,style=getComputedStyle(el),opacity=Number(getComputedStyle(pointer).opacity),x=parseFloat(style.getPropertyValue('--native-presentation-x'))/100,y=parseFloat(style.getPropertyValue('--native-presentation-y'))/100;const obs={t,opacity,x,y};
       if(t>=a.atSeconds-.1&&t<=a.atSeconds+.22&&opacity>.1&&Math.abs(x-a.devicePointPx[0]/a.deviceSizePx[0])<.11&&Math.abs(y-a.devicePointPx[1]/a.deviceSizePx[1])<.11&&!video.paused){if(a.pauseAfter)video.pause();resolve(obs);return;}
       if(performance.now()-start>18000){reject(Error('Native clock pointer missing '+JSON.stringify({a,obs})));return;}requestAnimationFrame(sample);};sample();
    }),{...a,pauseAfter:a===receipts.at(-1)});
    const style=await stage.locator('.native-presentation-pointer').evaluate(el=>{const s=getComputedStyle(el);return [s.backgroundColor,s.borderTopWidth,s.boxShadow,el.childElementCount]});assert.deepEqual(style,['rgba(128, 128, 128, 0.42)','0px','none',0]);const marker=await stage.locator('.native-presentation-pointer').boundingBox();assert(marker&&marker.width>=13.5&&marker.width<=18.7,'Actual grey marker remains subtle after zoom');o.markerWidthPx=marker.width;
    observed.push(o);
   }
   if(["checkbox","select","glass-button"].includes(v.componentId))await stage.screenshot({path:'test-output/fresh-grey-'+v.framework+'-'+v.componentId+'-'+v.theme+'.png'});
   await p.getByRole('button',{name:'Hide guided motion'}).click();await expect(stage).toHaveAttribute('data-native-presentation','false');
  }
  results.push({framework:v.framework,componentId:v.componentId,theme:v.theme,sha256:v.sha256,duration:dimensions[2],actualPointerReceipts:observed,recordedThemeSource:v.themeRecapture.implementationSourceUrl});console.log('PASS fresh actual theme',sourceKey(v));
 }
 await ctx.close();
 await writeFile('test-output/fresh-theme-browser-proof.json',JSON.stringify({legacyPrimary:manifest.videos.length,freshThemeRecordings:fresh.length,freshBothThemePairs:both.size,results},null,2)+'\n');
}finally{await browser.close();}
