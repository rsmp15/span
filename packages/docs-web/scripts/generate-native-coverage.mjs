// Generate only from the final verified source, recording and actual still manifests.
import {readFile,writeFile} from "node:fs/promises";
import {createHash} from "node:crypto";
import {exampleSetup} from "../src/example-setup.mjs";
import assert from "node:assert/strict";
const root=new URL("../",import.meta.url),publicRoot=new URL("public/",root);
const read=async path=>readFile(new URL(path,root));
const hash=bytes=>createHash("sha256").update(bytes).digest("hex");
const [catalogRaw,snippetsRaw,videosRaw,stillsRaw]=await Promise.all([
 read("../../catalog/components.json"),read("src/snippets.json"),read("public/native-videos/manifest.json"),read("public/native-stills/manifest.json")
]);
const catalog=JSON.parse(catalogRaw).components,snippets=JSON.parse(snippetsRaw),videos=JSON.parse(videosRaw).videos,stills=JSON.parse(stillsRaw).stills;
const ids=new Set(catalog.map(c=>c.id));assert.equal(ids.size,catalog.length);assert.deepEqual(new Set(Object.keys(snippets)),ids);
const keys={flutter:"flutter",swiftui:"swift",kotlin:"kotlin"};
const keyOf=(framework,id)=>framework+"/"+id,videoPairs=new Set(videos.map(v=>keyOf(v.framework,v.componentId))),stillPairs=new Set(stills.map(s=>keyOf(s.framework,s.componentId)));
assert.equal(videoPairs.size,videos.length);assert.equal(stillPairs.size,stills.length);
const sourcePairs=new Set(),frameworks=[];
for(const [framework,key] of Object.entries(keys)){
 const available=[...ids].filter(id=>Boolean(snippets[id]?.[key]));
 const recording=[],stillOnly=[],withBoth=[],withoutMedia=[],copyValidated=[],withoutCopySdkProof=[];
 for(const id of available){
  const pair=keyOf(framework,id);sourcePairs.add(pair);const hasVideo=videoPairs.has(pair),hasStill=stillPairs.has(pair),src=snippets[id][key];
  if(hasVideo){recording.push(id);if(hasStill)withBoth.push(id)}
  else if(hasStill)stillOnly.push(id);else withoutMedia.push(id);
  if(src.copyValidation){
    assert.equal(src.copyValidation.sourceSha256,hash(src.code));
    assert.ok(src.source.includes("/blob/"+src.copyValidation.sourceCommit+"/"));
    const setup=exampleSetup(framework,id,src);
    assert.equal(src.copyValidation.setupSha256,hash(JSON.stringify(setup)),pair+" installation digest");
    copyValidated.push(id);
  }
  else withoutCopySdkProof.push(id);
 }
 assert.equal(available.length,recording.length+stillOnly.length+withoutMedia.length);
 assert.equal(available.length,copyValidated.length+withoutCopySdkProof.length);
 frameworks.push({framework,sourceBacked:available.length,recordingPairs:recording.length,stillOnlyPairs:stillOnly.length,stillRecordingOverlaps:withBoth.length,actualNativeVisualPairs:recording.length+stillOnly.length,noMediaPairs:withoutMedia.length,copySdkValidatedPairs:copyValidated.length,noCopySdkProofPairs:withoutCopySdkProof.length,stillOnlyComponents:stillOnly.sort(),withoutMediaComponents:withoutMedia.sort(),withoutCopySdkProofComponents:withoutCopySdkProof.sort()});
}
for(const id of [...videoPairs,...stillPairs])assert.ok(sourcePairs.has(id),"Native evidence has no exact source-backed component pair: "+id);
const sum=k=>frameworks.reduce((n,v)=>n+v[k],0);
const totals=Object.fromEntries(["sourceBacked","recordingPairs","stillOnlyPairs","stillRecordingOverlaps","actualNativeVisualPairs","noMediaPairs","copySdkValidatedPairs","noCopySdkProofPairs"].map(k=>[k,sum(k)]));
assert.equal(totals.recordingPairs,videos.length);assert.equal(totals.stillOnlyPairs+totals.stillRecordingOverlaps,stills.length);assert.equal(totals.sourceBacked,sourcePairs.size);
const result={schemaVersion:1,scope:"Count each source pair once. Recording overlaps with stills are shown separately. Copy checks cover the exact file, its launcher and a native layout measurement. They do not establish every state, frame or platform.",catalogFamilies:ids.size,provenance:{catalogSha256:hash(catalogRaw),snippetsSha256:hash(snippetsRaw),nativeVideoManifestSha256:hash(videosRaw),nativeStillManifestSha256:hash(stillsRaw)},frameworks,totals};
await writeFile(new URL("native-coverage.json",publicRoot),JSON.stringify(result,null,2)+"\n");console.log("Source/native evidence coverage",JSON.stringify(totals));
