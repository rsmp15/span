import {readFile,writeFile,mkdir} from "node:fs/promises";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import assert from "node:assert/strict";
import {fileURLToPath} from "node:url";
const media=new URL("../public/native-videos/",import.meta.url);
const current=JSON.parse(await readFile(new URL("manifest.json",media),"utf8"));
const ids=["button","checkbox","motion-add-to-cart"],frameworks=["flutter","swiftui","kotlin"];
const expected=new Set(frameworks.flatMap(f=>ids.map(id=>f+"/"+id)));
const benchmarkScriptDigest=createHash("sha256").update(await readFile(new URL("./benchmark-native-formats.mjs",import.meta.url))).digest("hex");
const reviewedSetupDigest="59777d26f4655ef752873dfdcca33ddaad22739853ddb9cf7d72db33cc130931";
const snapshots=[
 {file:"format-benchmark-reviewed-kotlin8.json",sha256:"7a0670309ac986aa725e3bafde194b03a846989969d41c1e6ff9d5225217d2fd",run:"52028393129",measuredDate:"2026-12-27T00:06:40.561Z"},
 {file:"format-benchmark-reviewed-revised.json",sha256:"1215fd6a08d5b096592b390ade3c7a3ecfd177b1bd53f49b88c7c829c3dba448",run:"52013158261",measuredDate:"2026-12-26"},
 {file:"format-benchmark-reviewed.json",sha256:"6546e6ad4a0e2177f6d273668e14f8f0c1c1c6af18daa15e0e765f4b064bf4d0",run:"52002007341",measuredDate:"2026-12-26"}
];
let matched=false;
let measurement=null;
const testedOutput=new URL("../test-output/",import.meta.url);
for(const candidate of snapshots){
 const raw=await readFile(new URL(candidate.file,media));
 assert.equal(createHash("sha256").update(raw).digest("hex"),candidate.sha256,"Reviewed benchmark evidence digest changed");
 const rows=JSON.parse(raw);
 assert.equal(rows.length,9);
 assert.deepEqual(new Set(rows.map(row=>row.framework+"/"+row.componentId)),expected);
 assert.ok(rows.every(row=>row.fps===8&&row.network.rttMs===80&&row.network.downKbps===1500&&row.network.upKbps===750&&row.network.coldCache===true),"Reviewed measurement setup changed");
 if(benchmarkScriptDigest===reviewedSetupDigest&&rows.every(row=>current.videos.some(v=>v.framework===row.framework&&v.componentId===row.componentId&&v.sha256===row.sourceSha256))){
  const output=new URL("../test-output/",import.meta.url);await mkdir(output,{recursive:true});
  await writeFile(new URL("native-format-benchmark.json",output),raw);
  console.log("Reused exact previously measured nine source clips from successful run "+candidate.run+"; all nine source SHA-256 hashes and exact benchmark script/control setup match. No new timing measurement claimed.");
  measurement={kind:"reused-exact-reviewed",run:candidate.run,measuredDate:candidate.measuredDate,sourceFile:candidate.file,setupSha256:benchmarkScriptDigest};
  matched=true;break;
 }
}
if(!matched){
 console.log("Benchmark script or at least one pilot source changed, or no reviewed snapshot matched all nine exact source hashes; rerunning actual pilot benchmark.");
 execFileSync(process.execPath,[fileURLToPath(new URL("./benchmark-native-formats.mjs",import.meta.url)),...ids.map(x=>"--id="+x)],{stdio:"inherit"});
 measurement={kind:"measured-this-build",run:process.env.GITHUB_RUN_ID??null,measuredDate:new Date().toISOString(),setupSha256:benchmarkScriptDigest};
}
const raw=await readFile(new URL("native-format-benchmark.json",testedOutput)),rows=JSON.parse(raw);
assert.equal(rows.length,9);assert.deepEqual(new Set(rows.map(row=>row.framework+"/"+row.componentId)),expected);
assert.ok(rows.every(row=>row.fps===8&&row.network.rttMs===80&&row.network.downKbps===1500&&row.network.upKbps===750&&row.network.coldCache===true&&current.videos.some(v=>v.framework===row.framework&&v.componentId===row.componentId&&v.sha256===row.sourceSha256)),"Current benchmark must match all nine actual native source digests and controlled setup.");
const median=values=>{assert.equal(values.length,9);assert.ok(values.every(Number.isFinite));return [...values].sort((a,b)=>a-b)[4]};
const formats=[["H.264 MP4","sample.mp4"],["WebM VP9","sample.webm"],["Animated WebP","sample.webp"],["GIF","sample.gif"]];
const report={schemaVersion:1,scope:"Controlled nine-clip lab comparison; not production network performance",measurement,buildRun:process.env.GITHUB_RUN_ID??null,buildSourceCommit:process.env.GITHUB_SHA??null,evidenceSha256:createHash("sha256").update(raw).digest("hex"),sourceSamples:rows.map(row=>({framework:row.framework,componentId:row.componentId,sourceSha256:row.sourceSha256})),fps:8,network:{rttMs:80,downKbps:1500,upKbps:750,coldCache:true},medians:formats.map(([format,key])=>({format,bytes:median(rows.map(row=>row.formats[key].bytes)),firstFrameMs:median(rows.map(row=>row.formats[key].firstFrame.medianMs))}))};
await writeFile(new URL("format-benchmark-current.json",media),raw);
await writeFile(new URL("format-benchmark-current-meta.json",media),JSON.stringify(report,null,2)+"\n");
console.log("Current exact benchmark public lab metadata",JSON.stringify(report));

