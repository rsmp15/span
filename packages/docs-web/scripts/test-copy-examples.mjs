// Run against the built Next.js export served by scripts/serve-static.mjs.
// Use the actual clipboard, deep links, framework tabs and downloaded documents.
import {chromium, expect} from "@playwright/test";
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {readFile} from "node:fs/promises";
import {exampleSetup} from "../src/example-setup.mjs";

const base = "http://127.0.0.1:8766";
const snippets = JSON.parse(await readFile(new URL("../src/snippets.json", import.meta.url)));
const keys = {flutter:"flutter", swiftui:"swift", kotlin:"kotlin"};
const names = Object.keys(keys);
const digest = value => createHash("sha256").update(value).digest("hex");
const counts = {flutter:0, swiftui:0, kotlin:0};
const errors = [];
const browser = await chromium.launch();
const context = await browser.newContext({
  viewport:{width:1440,height:900}, permissions:["clipboard-read","clipboard-write"],
  reducedMotion:"reduce", acceptDownloads:true,
});
const page = await context.newPage();
page.setDefaultTimeout(10000);
page.on("pageerror", error => errors.push(String(error)));
const readClipboard = () => page.evaluate(() => navigator.clipboard.readText());

async function copy(button, expected, label) {
  await page.evaluate(() => navigator.clipboard.writeText(""));
  await button.click();
  await expect(button).toHaveText("Copied");
  assert.equal(await readClipboard(), expected, label+" clipboard");
}
async function verify(id, framework, first, download) {
  const tag = framework+"/"+id;
  const key = keys[framework];
  const item = snippets[id][key];
  const setup = exampleSetup(framework,id,item);
  const tab = page.locator("#native-framework-"+key);
  if (!first) await tab.click();
  await expect(tab).toHaveAttribute("aria-selected","true");
  assert.equal(new URL(page.url()).searchParams.get("framework"),framework,tag);
  const panel = page.locator("#native-usage-panel");
  await expect(panel).toHaveAttribute("aria-labelledby","native-framework-"+key);
  assert.equal(await panel.locator("pre code").textContent(),item.code,tag+" rendered code");
  const sourceButton = page.getByRole("button",{name:"Copy code",exact:true});
  await copy(sourceButton,item.code,tag);
  const installation = page.locator("[data-example-setup]");
  await expect(installation).toHaveAttribute("data-example-setup",setup.revision);
  const summary = installation.locator("summary");
  await expect(summary).toContainText(setup.entryPoint);
  await expect(summary).toContainText(setup.fileName);
  await summary.click();
  await expect(installation).toContainText(setup.instruction);
  const deprecated=installation.getByText("Flutter 3.47.0 reports this opt-out as deprecated.",{exact:false});
  if (framework==="flutter" && id.startsWith("glass-") && id!=="glass-view") {
    await expect(deprecated).toBeVisible();
  } else {
    await expect(deprecated).toHaveCount(0);
  }
  await expect(installation.locator("a")).toHaveAttribute("href",setup.packageSource);
  assert.deepEqual(await installation.locator("pre code").allTextContents(),setup.steps.map(s=>s.code),tag+" launchers");
  const dimensions = await page.evaluate(()=>[document.documentElement.scrollWidth,innerWidth]);
  assert(dimensions[0]<=dimensions[1]+1,tag+" overflows "+dimensions);
  if (download) {
    for (const s of setup.steps) {
      await copy(installation.getByRole("button",{name:"Copy "+s.label,exact:true}),s.code,tag+" "+s.label);
    }
  }
  const validation = page.locator("[data-source-copy-validation]");
  assert(item.copyValidation,tag+" needs native evidence");
  if (item.copyValidation) {
    const proof = item.copyValidation;
    assert.equal(proof.sourceSha256,digest(item.code));
    assert.equal(proof.sourceCommit,setup.revision);
    await expect(validation).toContainText(proof.status);
    if (download) {
      if (!await validation.evaluate(el=>el.open)) await validation.locator("summary").click();
      await expect(validation.locator(".native-video-checksum").first()).toBeVisible();
      assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
      await validation.locator("summary").click();
    }
    await expect(validation).toContainText(proof.sourceSha256);
    await expect(validation.locator("a").first()).toHaveAttribute("href",proof.job??proof.run);
    if (proof.setupSha256) {
      assert.equal(proof.setupSha256,digest(JSON.stringify(setup)));
      await expect(validation).toContainText(proof.setupSha256);
    }
    await expect(validation.locator("a").last()).toHaveAttribute("href","https://github.com/rsmp15/span/tree/"+proof.consumerCommit);
    if (proof.iosJob) await expect(validation.locator("a").nth(1)).toHaveAttribute("href",proof.iosJob);
  } else {
    await expect(validation).toHaveCount(0);
  }

  const md = page.getByRole("link",{name:"Download MD",exact:true});
  const path = "./docs/"+framework+"/"+id+".md";
  await expect(md).toHaveAttribute("href",path);
  const expected = await readFile(new URL("../out/"+path,import.meta.url),"utf8");
  for (const text of [item.code,item.source,setup.packageSource,setup.entryPoint,...setup.steps.map(s=>s.code)]) {
    assert(expected.includes(text),tag+" Markdown content");
  }
  if (download) {
    const pending = page.waitForEvent("download");
    await md.click();
    const file = await pending;
    assert.equal(await readFile(await file.path(),"utf8"),expected,tag+" download");
    await page.getByRole("button",{name:"More document actions"}).click();
    await page.getByRole("button",{name:"Copy Markdown",exact:true}).click();
    await expect(page.locator(".span-page-actions [role=status]")).toHaveText("Copied");
    assert.equal(await readClipboard(),expected,tag+" Markdown clipboard");
  }
  counts[framework]++;
}

try {
  const ids = Object.keys(snippets);
  assert.equal(ids.length,133);
  for (const [n,id] of ids.entries()) {
    // Exercise mobile and desktop layouts in all four native families.
    const sample = ["button","motion-button","glass-button","chat-attachment","number-stepper"].includes(id);
    const width = n%3===0||id==="chat-attachment"?320:1440;
    await page.setViewportSize({width,height:900});
    const order = names.slice(n%3).concat(names.slice(0,n%3));
    const url = base+"/?component="+id+"&framework="+order[0];
    await page.goto(url,{waitUntil:"domcontentloaded"});
    for (const framework of order) {
      try { await verify(id,framework,framework===order[0],sample); }
      catch (error) { console.error("Failure on "+id+" / "+framework+" at "+width+"px"); throw error; }
    }
    if ((n+1)%10===0) console.log("Clipboard checks completed",counts);
  }
  // A browser without Clipboard API access must select exactly the right
  // source, including whitespace. No mocked success or substitute clipboard.
  await page.addInitScript(()=>Object.defineProperty(navigator,"clipboard",{value:undefined}));
  await page.setViewportSize({width:320,height:850});
  await page.goto(base+"/?component=chat-attachment&framework=flutter",{waitUntil:"domcontentloaded"});
  for (const framework of names) {
    const key=keys[framework];
    const entry=snippets["chat-attachment"][key];
    const setup=exampleSetup(framework,"chat-attachment",entry);
    await page.locator("#native-framework-"+key).click();
    const installation=page.locator("[data-example-setup]");
    await installation.locator("summary").click();
    for (const [label,code] of [["Copy code",entry.code],["Copy "+setup.steps[0].label,setup.steps[0].code]]) {
      const button=page.getByRole("button",{name:label,exact:true});
      await button.click();
      await expect(button).toHaveText("Selected · copy manually");
      assert.equal(await page.evaluate(()=>getSelection().getRangeAt(0).toString()),code);
      assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
    }
  }
  console.log("PASS exact manual copy selection with no clipboard API");
  assert.deepEqual(errors,[]);
  assert.deepEqual(counts,{flutter:133,swiftui:133,kotlin:133});
  const response = await context.request.get(base+"/native-coverage.json");
  assert.equal(response.status(),200);
  const coverage = await response.json();
  assert.equal(coverage.totals.sourceBacked,399);
  assert.equal(coverage.totals.copySdkValidatedPairs,399);
  assert.equal(coverage.totals.noCopySdkProofPairs,0);
  for (const row of coverage.frameworks) {
    assert.equal(row.copySdkValidatedPairs,Object.values(snippets).filter(group=>group[keys[row.framework]].copyValidation).length);
  }
  console.log("PASS source and install instructions in built site",counts,coverage.totals);
} finally {
  await browser.close();
}
