import {chromium,expect} from "@playwright/test";
import {mkdir,readFile} from "node:fs/promises";
import assert from "node:assert/strict";
const examples=JSON.parse(await readFile("src/snippets.json","utf8"));
const root="http://127.0.0.1:8766/";
const path="test-output/films/";
await mkdir(path,{recursive:true});
const browser=await chromium.launch({channel:"chrome"});
try {
  for (const width of [1440,602,390,320,430,820,1101]) {
    const page=await browser.newPage({viewport:{width,height:width===1440?980:width===602?732:844},permissions:["clipboard-read","clipboard-write"]});
    const errors=[];
    page.on("pageerror",e=>errors.push(String(e)));
    await page.goto(root+"?theme="+(width===390?"light":"dark"));
    const group=page.locator(".compare-row");
    const loaded=()=>page.waitForFunction(()=>document.querySelectorAll(".compare-phone video").length===3&&
      [...document.querySelectorAll(".compare-phone video")].every(v=>v.readyState>=2&&v.videoWidth===1920&&v.videoHeight===1080&&v.currentTime>0));
    await loaded();
    await page.getByRole("button",{name:"Pause demo"}).click();
    await page.evaluate(()=>document.fonts.ready);
    if(width!==390)await expect(group.locator("[data-composited]")).toHaveCount(3);
    const hero=await page.locator(".span-hero").evaluate(node=>{
      const box=selector=>node.querySelector(selector).getBoundingClientRect();
      const prism=box(".span-prism"),copy=box("p");
      // Allow for the transparent margin of the SVG on its left edge.
      return {horizontal:prism.left+prism.width*.25-copy.right,vertical:copy.top-prism.bottom};
    });
    assert(Math.max(hero.horizontal,hero.vertical)>=2,"Span mark overlaps hero copy at "+width+"px "+JSON.stringify(hero));
    await page.screenshot({path:path+"home-"+width+".png"});
    if(width===602||width===1440){
      const bg=()=>page.locator(".compare-stage").evaluate(el=>getComputedStyle(el).backgroundColor);
      const times=()=>group.locator("video").evaluateAll(v=>v.map(n=>n.currentTime));
      const before=await times();
      assert.equal(await bg(),"rgb(21, 21, 22)");
      await page.getByRole("button",{name:"Dark mode. Switch to light"}).click();
      await expect(group.locator("[data-composited]")).toHaveCount(0);
      assert.equal(await bg(),"rgb(244, 244, 244)");
      await page.screenshot({path:path+"light-"+width+".png"});
      await page.getByRole("button",{name:"Light mode. Switch to dark"}).click();
      await expect(group.locator("[data-composited]")).toHaveCount(3);
      assert.deepEqual(await times(),before);
      assert(await group.locator("canvas").evaluateAll(nodes=>nodes.every(el=>{
        const ctx=el.getContext('2d');
        const pixel=(x,y)=>ctx.getImageData(x,y,1,1).data;
        return pixel(0,540)[3]===0&&pixel(480,540)[3]===255;
      })));
      // The first real Compose Switch press lands on its white thumb.
      // Half-opacity #808080 over white decodes to ~192 in every channel.
      // Compare that same frame in the dark compositor and in light mode.
      const compose=group.locator('video[src$="kotlin/switch.mp4"]');
      await compose.evaluate(v=>new Promise((resolve,reject)=>{
        v.addEventListener("seeked",()=>resolve(true),{once:true});
        v.addEventListener("error",()=>reject(new Error("seek failed")),{once:true});
        v.currentTime=113.2/60;
      }));
      const probe=()=>compose.evaluate(v=>{
        const stage=v.parentElement;
        let c=stage.querySelector("canvas");
        const dark=stage.hasAttribute("data-composited");
        if(!dark){
          c=document.createElement("canvas");
          c.width=960;c.height=1080;
          c.getContext("2d").drawImage(v,480,0,960,1080,0,0,960,1080);
        }
        const rgba=c.getContext("2d").getImageData(740,586,1,1).data;
        return [...rgba].slice(0,3);
      });
      const grey=rgb=>rgb.every(n=>n>=179&&n<=206)&&Math.max(...rgb)-Math.min(...rgb)<10;
      await expect.poll(async()=>grey(await probe())).toBe(true);
      const darkPixel=await probe(),position=await compose.evaluate(v=>v.currentTime);
      await group.locator("video").evaluateAll(videos=>Promise.all(videos.slice(0,2).map((v,i)=>new Promise(resolve=>{
        v.addEventListener("seeked",resolve,{once:true});v.currentTime=(i?192.2:114.2)/60;
      }))));
      await page.locator(".compare-stage").screenshot({path:path+"cursor-dark-"+width+".png"});
      await page.getByRole("button",{name:"Dark mode. Switch to light"}).click();
      await expect(group.locator("[data-composited]")).toHaveCount(0);
      const lightPixel=await probe();
      assert(grey(lightPixel)&&lightPixel.every((n,i)=>Math.abs(n-darkPixel[i])<=4));
      assert.equal(await compose.evaluate(v=>v.currentTime),position);
      await page.locator(".compare-stage").screenshot({path:path+"cursor-light-"+width+".png"});
      await page.getByRole("button",{name:"Light mode. Switch to dark"}).click();
      await expect(group.locator("[data-composited]")).toHaveCount(3);
      console.log("PASS grey cursor in both themes",width,darkPixel,lightPixel);
    }
    const buttonNamed=name=>page.getByRole("button",{name,exact:true});
    const drawer=page.locator("#nd-sidebar-mobile");
    const mobile=width<768;
    const nav=mobile?drawer:page.locator("#nd-sidebar");
    if(mobile)await buttonNamed("Open menu").click();
    await expect(nav).toBeVisible();
    await expect(nav.locator('a[href^="?component="]')).toHaveCount(133);
    assert(await nav.locator("nav a,nav summary").evaluateAll(rows=>rows.every(row=>
      row.firstElementChild?.matches('svg[data-nav-icon][aria-hidden="true"]'))));
    await nav.locator("summary").filter({hasText:/^Buttons$/}).click();
    await expect(nav.locator('a[href="?component=close-button"]')).toBeVisible();
    if(width===390)await page.screenshot({path:path+"drawer.png"});
    if(mobile){
      await page.keyboard.press("Escape");
      await expect(drawer).not.toBeVisible();
      await expect(buttonNamed("Open menu")).toBeFocused();
    }else{
      await buttonNamed("Hide sidebar").click();
      await expect(nav).toBeHidden();
      await buttonNamed("Show sidebar").click();
      await expect(nav).toBeVisible();
    }
    if(mobile)await buttonNamed("Search catalog").click();
    else await page.keyboard.press("Control+k");
    const finder=page.getByRole("combobox",{name:"Search docs and components"});
    await expect(finder).toBeFocused();
    await finder.fill("motion switch");
    await expect(page.locator("#span-results a")).toHaveCount(1);
    await expect(page.locator("#span-results a")).toHaveAttribute("href","?component=motion-switch");
    await finder.fill("switch");
    await finder.press("ArrowDown");
    await expect(finder).toHaveAttribute("aria-activedescendant","span-option-1");
    if(width===1440)await page.screenshot({path:path+"search.png"});
    await page.keyboard.press("Escape");
    await expect(finder).toHaveCount(0);
    await buttonNamed("View code").click();
    const sample=page.locator("#demo-source");
    await expect(sample.locator(".source-toolbar")).toBeInViewport();
    for(const [platform,key,slug] of [["SwiftUI","swift","swiftui"],["Compose","kotlin","kotlin"],["Flutter","flutter","flutter"]]){
      await sample.getByRole("button",{name:platform,exact:true}).click();
      assert.equal(await sample.locator("pre code").textContent(),examples.switch[key].code);
      await expect(sample.getByRole("link")).toHaveAttribute("href","?component=switch&framework="+slug+"#install-example");
    }
    await sample.getByRole("button",{name:"Copy example"}).click();
    assert.equal(await page.evaluate(()=>navigator.clipboard.readText()),examples.switch.flutter.code);
    if(width===1440||width===390)await buttonNamed("Close example").click();
    else await buttonNamed("Hide code").click();
    await expect(sample).toBeHidden();
    await expect(page.locator("#setup a")).toHaveCount(3);
    console.log("PASS icons, keyboard navigation, SDK switching and exact copy",width);
    await expect(group.locator("video")).toHaveCount(3);
    assert(await group.locator("video").evaluateAll(nodes=>nodes.every(v=>v.paused&&v.clientWidth/v.clientHeight>.72)));
    assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    assert(!/native video thumbnails|native recording pending|owner-supplied|Build once in spirit/i.test(await page.locator("body").innerText()));
    await page.getByRole("button",{name:"Replay demo"}).click();
    await loaded();
    if(width===1440) {
      await page.locator("#nd-sidebar input").fill("cart");
      await expect(page.locator("#nd-sidebar a[href='?component=motion-add-to-cart']")).toBeVisible();
      await page.locator("#nd-sidebar input").fill("");
      for(const value of ["accordion","motion-add-to-cart","checkbox","tabs","select","switch"]) {
        await page.locator(".compare-selection select").selectOption(value);
        await loaded();
        assert(await group.locator("video").evaluateAll((nodes,name)=>nodes.every(v=>v.currentSrc.endsWith("/"+name+".mp4")),value));
      }
    }
    if(width===602||width===1440||width===390){
      const cards=page.locator(".gallery-card[data-demo]");
      await expect(cards).toHaveCount(133);
      const preferred=page.locator("#native-thumbnail-framework");
      const card=id=>page.locator('.gallery-card[data-demo="'+id+'"]');
      const button=card("flutter/button.mp4");
      await button.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));
      await expect.poll(()=>button.locator("video").evaluate(v=>v.currentTime)).toBeGreaterThan(2.15);
      if(width!==390)await expect(button.locator("[data-composited]")).toHaveCount(1);
      await page.screenshot({path:path+"gallery-"+width+".png"});
      const active=page.locator(".gallery-card video");
      assert((await active.count())>0&&(await active.count())<12);
      assert(await active.evaluateAll(nodes=>nodes.every(v=>v.currentSrc.includes("/demos/")&&v.clientWidth/v.clientHeight>.775)));
      await expect(button.locator("img")).toHaveCount(0);
      await page.getByRole("button",{name:"Pause previews"}).click();
      await expect.poll(()=>active.evaluateAll(nodes=>nodes.every(v=>v.paused))).toBe(true);
      if(width===602){
        await page.getByRole("button",{name:"Play previews"}).click();
        for(const f of ["swiftui","kotlin","flutter"]){
          await preferred.selectOption(f);
          await expect(card(f+"/button.mp4")).toHaveCount(1);
          await expect(cards).toHaveCount(133);
          await card(f+"/button.mp4").evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));
          await expect.poll(()=>card(f+"/button.mp4").locator("video").evaluate(v=>v.videoWidth)).toBe(1920);
          await expect(card("kotlin/autocomplete.mp4").locator("a")).toHaveAttribute("href","?component=autocomplete&framework=kotlin");
          await expect(card("kotlin/autocomplete.mp4").locator("small")).toHaveText("Kotlin Compose · Android");
        }
      }
      await group.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));
      await loaded();
      console.log("PASS theme, caption, real video cards, offscreen suspension, pause",width);
    }
    await group.getByRole("link",{name:"Open Switch in SwiftUI"}).click();
    for(const f of ["swiftui","kotlin","flutter"]){
      await page.locator("#native-framework-"+(f==="swiftui"?"swift":f)).click();
      const video=page.locator('[data-film="'+f+'/switch.mp4"] video');
      await expect(video).toBeVisible();
      await expect.poll(()=>video.evaluate(v=>v.videoWidth)).toBe(1920);
      await page.getByRole("button",{name:"Pause demo"}).click();
      await page.getByRole("slider",{name:"Seek demo"}).press("End");
      await page.getByRole("slider",{name:"Seek demo"}).press("Home");
      if(width!==390)await expect(page.locator(".component-film [data-composited]")).toHaveCount(1);
      await expect(page.locator(".film-links a")).toHaveAttribute("href","./demos/"+f+"/switch.mp4");
      await expect(page.locator("[data-example-setup]")).toBeVisible();
    }
    await page.getByRole("button",{name:"Original recording"}).click();
    await expect(page.locator(".native-phone-frame")).toBeVisible();
    await page.getByRole("button",{name:"Show demo"}).click();
    await expect(page.locator(".component-film")).toBeVisible();
    assert.deepEqual(errors,[]);
    await page.close();
    console.log("PASS home, comparison, playback, platform, source, original",width);
  }
  const journey=await browser.newPage({viewport:{width:390,height:750}});
  await journey.goto(root);
  await journey.getByRole("button",{name:"View code"}).click();
  await journey.getByRole("group",{name:"Example platform"}).getByRole("button",{name:"SwiftUI"}).click();
  await journey.getByRole("link",{name:"Install this example"}).click();
  await expect(journey.locator("#install-example")).toHaveJSProperty("open",true);
  await expect(journey.locator("#install-example summary")).toBeInViewport();
  await expect(journey.locator("#native-usage-panel code")).toHaveText(examples.switch.swift.code);
  await journey.keyboard.press("Control+k");
  const jump=journey.getByRole("combobox",{name:"Search docs and components"});
  await jump.fill("motion switch");
  await jump.press("Enter");
  await expect(journey.getByRole("heading",{name:"Motion Switch",exact:true})).toBeVisible();
  await journey.close();
  console.log("PASS preview to SwiftUI setup and Motion Switch search navigation");
  const page=await browser.newPage({reducedMotion:"reduce"});
  await page.goto(root);
  await expect(page.locator(".compare-phone video")).toHaveCount(3);
  assert(await page.locator(".compare-phone video").evaluateAll(nodes=>nodes.every(v=>v.paused)));
  const start=page.locator('.gallery-card[data-demo="flutter/button.mp4"]');
  await start.evaluate(el=>el.scrollIntoView({block:"center",behavior:"instant"}));
  await expect(start.locator("video")).toHaveCount(1);
  assert(await start.locator("video").evaluate(v=>v.paused));
  console.log("PASS reduced motion");
}finally{await browser.close()}
