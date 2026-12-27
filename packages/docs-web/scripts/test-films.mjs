import {chromium,expect} from "@playwright/test";
import {mkdir} from "node:fs/promises";
import assert from "node:assert/strict";
const root="http://127.0.0.1:8766/";
const path="test-output/films/";
await mkdir(path,{recursive:true});
const browser=await chromium.launch({channel:"chrome"});
try {
  for (const width of [1440,390,320,430]) {
    const page=await browser.newPage({viewport:{width,height:width===1440?980:844},permissions:["clipboard-read","clipboard-write"]});
    const errors=[];
    page.on("pageerror",e=>errors.push(String(e)));
    await page.goto(root+"?theme="+(width===390?"light":"dark"));
    const group=page.locator(".compare-row");
    const loaded=()=>page.waitForFunction(()=>document.querySelectorAll(".compare-phone video").length===3&&
      [...document.querySelectorAll(".compare-phone video")].every(v=>v.readyState>=2&&v.videoWidth===1920&&v.videoHeight===1080&&v.currentTime>0));
    await loaded();
    await page.getByRole("button",{name:"Pause demo"}).click();
    await page.evaluate(()=>document.fonts.ready);
    await page.screenshot({path:path+"home-"+width+".png"});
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
    await group.getByRole("link",{name:"Open Switch in SwiftUI"}).click();
    for(const f of ["swiftui","kotlin","flutter"]){
      await page.locator("#native-framework-"+(f==="swiftui"?"swift":f)).click();
      const video=page.locator('[data-film="'+f+'/switch.mp4"] video');
      await expect(video).toBeVisible();
      await expect.poll(()=>video.evaluate(v=>v.videoWidth)).toBe(1920);
      await page.getByRole("button",{name:"Pause demo"}).click();
      await page.getByRole("slider",{name:"Seek demo"}).press("End");
      await page.getByRole("slider",{name:"Seek demo"}).press("Home");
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
  const page=await browser.newPage({reducedMotion:"reduce"});
  await page.goto(root);
  await expect(page.locator(".compare-phone video")).toHaveCount(3);
  assert(await page.locator(".compare-phone video").evaluateAll(nodes=>nodes.every(v=>v.paused)));
  console.log("PASS reduced motion");
}finally{await browser.close()}
