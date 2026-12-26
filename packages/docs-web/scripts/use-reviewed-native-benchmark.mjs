import {readFile,writeFile,mkdir} from "node:fs/promises";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import assert from "node:assert/strict";
import {fileURLToPath} from "node:url";
const media=new URL("../public/native-videos/",import.meta.url);
const raw=await readFile(new URL("format-benchmark-reviewed.json",media));
const digest=createHash("sha256").update(raw).digest("hex");
assert.equal(digest,"6546e6ad4a0e2177f6d273668e14f8f0c1c1c6af18daa15e0e765f4b064bf4d0");
const reviewed=JSON.parse(raw),current=JSON.parse(await readFile(new URL("manifest.json",media),"utf8"));
const ids=["button","checkbox","motion-add-to-cart"],frameworks=["flutter","swiftui","kotlin"];
const expected=new Set(frameworks.flatMap(f=>ids.map(id=>f+"/"+id)));
const found=new Set(reviewed.map(row=>row.framework+"/"+row.componentId));
assert.deepEqual(found,expected);
const unchanged=reviewed.every(row=>current.videos.some(v=>v.framework===row.framework&&v.componentId===row.componentId&&v.sha256===row.sourceSha256));
if(unchanged){
 const output=new URL("../test-output/",import.meta.url);await mkdir(output,{recursive:true});
 await writeFile(new URL("native-format-benchmark.json",output),raw);
 console.log("Reused previously measured exact nine source clips from successful run 52002007341; all source SHA-256 hashes match. No new timing measurement claimed.");
}else{
 console.log("At least one pilot source changed; rerunning real pilot benchmark.");
 execFileSync(process.execPath,[fileURLToPath(new URL("./benchmark-native-formats.mjs",import.meta.url)),...ids.map(x=>"--id="+x)],{stdio:"inherit"});
}
