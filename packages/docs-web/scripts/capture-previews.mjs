import {chromium} from '@playwright/test';
import {mkdir,readFile,stat} from 'node:fs/promises';
const data=JSON.parse(await readFile(new URL('../src/snippets.json',import.meta.url),'utf8'));
const modes=['dark','light'];
const metadata=JSON.parse(await readFile(new URL('../../../catalog/components.json',import.meta.url),'utf8'));
const names=metadata.components.filter(c=>['core','motion'].includes(c.family)).map(c=>c.id);
if(names.length!==106||names.some(name=>!data[name])) throw Error('Expected 106 baseline web reference families');
await mkdir(new URL('../out/previews/',import.meta.url),{recursive:true});
const browser=await chromium.launch({headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
try{
 const tasks=names.flatMap(name=>modes.map(mode=>({name,mode})));
 // Four browser pages bound browser memory while rendering 212 actual React web demo thumbnails.
 await Promise.all(Array.from({length:4},async()=>{
  const page=await browser.newPage({viewport:{width:440,height:560},deviceScaleFactor:1});
  for(let task=tasks.shift();task;task=tasks.shift()){
   const {name,mode}=task;
   await page.goto('http://127.0.0.1:8765/?preview='+name+'&theme='+mode,{waitUntil:'domcontentloaded'});
   await page.locator('[data-preview-ready=true]').waitFor({state:'visible',timeout:45000});
   await page.waitForTimeout(900);
   const path=new URL('../out/previews/'+name+'-'+mode+'.png',import.meta.url).pathname;
   await page.screenshot({path,animations:'allow'});
   if((await stat(path)).size<1100)throw Error('Unexpected empty thumbnail: '+name+' '+mode);
   console.log('Captured React',name,mode);
  }
  await page.close();
 }));
}finally{await browser.close();}
