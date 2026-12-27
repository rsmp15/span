import {chromium,expect} from '@playwright/test';
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
const root='http://127.0.0.1:8766';
const files={'geist-sans.woff2':'67bf41ef6cef0fc7d3e1e5abe1e04e1e1d4ba0792ae2da13658b72c1b6b7c2ef','geist-mono.woff2':'a3046bc79f8898944237f1a313717eb814d269de934e00f8ab9501d473f84c6e','OFL.txt':'930853ee1daa68554d9e35c8a9175affb74f699fad9a5da6ee5ebe76379d9137'};
const sha=b=>createHash('sha256').update(b).digest('hex');
for(const [file,digest] of Object.entries(files))assert.equal(sha(await readFile(new URL('../public/fonts/'+file,import.meta.url))),digest);
await mkdir('test-output',{recursive:true});
const browser=await chromium.launch({headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
const results=[];
try{
 for(const width of [1440,320,390,430]){
  const context=await browser.newContext({viewport:{width,height:width===1440?1000:860},reducedMotion:'reduce'}),page=await context.newPage();
  const fonts=new Set();page.on('request',r=>{if(r.resourceType()==='font')fonts.add(r.url());});
  await page.goto(root+'/?guide=landing',{waitUntil:'domcontentloaded'});
  await expect(page.locator('#nd-page h1')).toBeVisible();
  const sans=await page.evaluate(async()=>{await document.fonts.load('400 16px Geist');await document.fonts.load('680 30px Geist');await document.fonts.ready;const c=document.createElement('canvas').getContext('2d');const t='Span frameworks • scalable developer interface 0123';c.font='400 16px Geist';const current=c.measureText(t).width;c.font='400 16px Arial';const previous=c.measureText(t).width;return {current,previous,body:getComputedStyle(document.body).fontFamily,faces:[...document.fonts].map(f=>({family:f.family.replaceAll('"',''),status:f.status,weight:f.weight})),page:document.documentElement.scrollWidth,viewport:innerWidth};});
  assert(sans.body.includes('Geist')&&sans.faces.some(f=>f.family==='Geist'&&f.status==='loaded'&&f.weight.includes('100 900')));
  assert(Math.abs(sans.current-sans.previous)>.5,"Actual loaded Geist glyph metrics differ from Arial");
  assert(sans.page<=width+1,"Landing overflow after actual typeface load");
  await page.screenshot({path:'test-output/typography-'+width+'-landing-geist.png'});
  // Controlled former typography stack in the identical rendered route, not a claim of an earlier deployment screenshot.
  const before=await page.addStyleTag({content:':root{--font-inter:Arial,sans-serif!important;--font-geist-mono:"SFMono-Regular",Consolas,monospace!important}.span-landing h2{font-family:ui-sans-serif,system-ui,-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif!important;font-weight:650!important;letter-spacing:-.045em!important}'});await page.screenshot({path:'test-output/typography-'+width+'-landing-former-stack.png'});await before.evaluate(node=>node.remove());
  await page.goto(root+'/?component=checkbox&framework=flutter',{waitUntil:'domcontentloaded'});
  await expect(page.locator('#nd-page h1')).toBeVisible();
  const pre=page.locator('#native-usage-panel pre');await expect(pre).toBeVisible();
  await page.evaluate(async()=>{await document.fonts.load('400 13px "Geist Mono"');await document.fonts.ready;});
  const detail=await page.evaluate(()=>{const code=document.querySelector('#native-usage-panel pre'),heading=document.querySelector('#nd-page h1'),tabs=[...document.querySelectorAll('[role=tab]')].filter(e=>e.getBoundingClientRect().width>0),c=document.createElement('canvas').getContext('2d');c.font='400 13px "Geist Mono"';return {body:getComputedStyle(document.body).fontFamily,heading:getComputedStyle(heading).fontFamily,headingSize:parseFloat(getComputedStyle(heading).fontSize),code:getComputedStyle(code).fontFamily,codeSize:parseFloat(getComputedStyle(code).fontSize),equalAdvance:Math.abs(c.measureText('MMMM').width-c.measureText('iiii').width),tabs:tabs.map(e=>({label:e.textContent,family:getComputedStyle(e).fontFamily,size:parseFloat(getComputedStyle(e).fontSize),clip:e.scrollWidth>e.clientWidth+1})),page:document.documentElement.scrollWidth,faces:[...document.fonts].map(f=>({family:f.family.replaceAll('"',''),status:f.status}))};});
  assert(detail.heading.includes('Geist')&&detail.code.includes('Geist Mono')&&detail.faces.some(f=>f.family==='Geist Mono'&&f.status==='loaded')&&detail.equalAdvance<.1);
  assert(detail.headingSize>=20&&detail.codeSize>=12&&detail.tabs.every(t=>t.size>=12&&!t.clip&&t.family.includes('Geist'))&&detail.page<=width+1,JSON.stringify(detail));
  await page.screenshot({path:'test-output/typography-'+width+'-detail-geist.png'});
  await pre.scrollIntoViewIfNeeded();await page.screenshot({path:'test-output/typography-'+width+'-code-geist.png'});
  await expect(page.getByRole('button',{name:'Copy code',exact:true})).toBeVisible();
  await page.goto(root+'/?guide=licenses',{waitUntil:'domcontentloaded'});await expect(page.getByRole('heading',{name:'Website typography'})).toBeVisible();
  await expect(page.getByRole('link',{name:'Geist SIL OFL license ↓'})).toHaveAttribute('href','./fonts/OFL.txt');
  for(const [file,digest] of Object.entries(files)){const response=await page.request.get(root+'/fonts/'+file);assert.equal(response.status(),200);assert.equal(sha(await response.body()),digest);}
  assert([...fonts].some(u=>u.endsWith('/fonts/geist-sans.woff2'))&&[...fonts].some(u=>u.endsWith('/fonts/geist-mono.woff2'))&&[...fonts].every(u=>u.startsWith(root+'/fonts/')),"Runtime font requests must be local only: "+JSON.stringify([...fonts]));
  await page.goto(root+'/?guide=landing&theme=light',{waitUntil:'domcontentloaded'});
  await expect(page.locator('html')).toHaveAttribute('data-theme','light');
  await expect(page.locator('#nd-page h1')).toBeVisible();
  await page.evaluate(async()=>{await document.fonts.load('400 16px Geist');await document.fonts.ready;});
  const lightLanding=await page.evaluate(()=>({mode:document.documentElement.dataset.theme,font:getComputedStyle(document.body).fontFamily,heading:getComputedStyle(document.querySelector('#nd-page h1')).fontFamily,width:document.documentElement.scrollWidth}));
  assert(lightLanding.mode==='light'&&lightLanding.font.includes('Geist')&&lightLanding.heading.includes('Geist')&&lightLanding.width<=width+1);
  await page.screenshot({path:'test-output/typography-'+width+'-light-landing-geist.png'});
  await page.goto(root+'/?component=checkbox&framework=flutter&theme=light',{waitUntil:'domcontentloaded'});
  await expect(page.locator('html')).toHaveAttribute('data-theme','light');
  await expect(page.locator('#native-usage-panel pre')).toBeVisible();
  await page.evaluate(async()=>{await document.fonts.load('400 13px "Geist Mono"');await document.fonts.ready;});
  const lightDetail=await page.evaluate(()=>({mode:document.documentElement.dataset.theme,font:getComputedStyle(document.querySelector('#native-usage-panel pre')).fontFamily,width:document.documentElement.scrollWidth,tabs:[...document.querySelectorAll('[role=tab]')].filter(e=>e.getBoundingClientRect().width>0).every(e=>e.scrollWidth<=e.clientWidth+1),faces:[...document.fonts].map(f=>({family:f.family.replaceAll('"',''),status:f.status}))}));
  assert(lightDetail.mode==='light'&&lightDetail.font.includes('Geist Mono')&&lightDetail.width<=width+1&&lightDetail.tabs&&lightDetail.faces.some(f=>f.family==='Geist Mono'&&f.status==='loaded'));
  await page.screenshot({path:'test-output/typography-'+width+'-light-detail-geist.png'});
  await page.locator('#native-usage-panel pre').scrollIntoViewIfNeeded();
  await page.screenshot({path:'test-output/typography-'+width+'-light-code-geist.png'});
  results.push({width,sans,detail,lightLanding,lightDetail,fonts:[...fonts]});await context.close();console.log('PASS actual local Geist font glyphs, headings, navigation, native tabs and code copy',width);
 }
 await writeFile('test-output/typography-proof.json',JSON.stringify({source:'official geist@1.10.0 unmodified WOFF2, SIL OFL 1.1',fontHashes:files,results},null,2)+'\n');
}finally{await browser.close();}
