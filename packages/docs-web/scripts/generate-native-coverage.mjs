// Generate only from the final verified source, recording and actual still manifests.
import {readFile,writeFile} from "node:fs/promises";
import {createHash} from "node:crypto";
import assert from "node:assert/strict";
const root=new URL("../",import.meta.url),publicRoot=new URL("public/",root);
const read=async path=>readFile(new URL(path,root));
const hash=bytes=>createHash("sha256").update(bytes).digest("hex");
const [catalogRaw,snippetsRaw,videosRaw,stillsRaw]=await Promise.all([
 read("../../catalog/components.json"),read("src/snippets.json"),read("public/native-videos/manifest.json"),read("public/native-stills/manifest.json")
]);
const catalog=JSON.parse(catalogRaw).components,snippets=JSON.parse(snippetsRaw),videoManifest=JSON.parse(videosRaw),videos=videoManifest.videos,fresh=videoManifest.themeVideos??[],stills=JSON.parse(stillsRaw).stills;
const ids=new Set(catalog.map(c=>c.id));assert.equal(ids.size,catalog.length);assert.deepEqual(new Set(Object.keys(snippets)),ids);
const keys={flutter:"flutter",swiftui:"swift",kotlin:"kotlin"};
const keyOf=(framework,id)=>framework+"/"+id,videoPairs=new Set(videos.map(v=>keyOf(v.framework,v.componentId))),stillPairs=new Set(stills.map(s=>keyOf(s.framework,s.componentId)));
assert.equal(videoPairs.size,videos.length);assert.equal(stillPairs.size,stills.length);
const freshKeys=new Set(fresh.map(v=>keyOf(v.framework,v.componentId)+"/"+v.theme));assert.equal(freshKeys.size,fresh.length);
const movingPairs=new Set([...videoPairs,...fresh.map(v=>keyOf(v.framework,v.componentId))]);
const sourcePairs=new Set(),frameworks=[];
for(const [framework,key] of Object.entries(keys)){
 const available=[...ids].filter(id=>Boolean(snippets[id]?.[key]));
 const recording=[],moving=[],stillOnly=[],withBoth=[],withoutMedia=[],copyValidated=[],withoutCopySdkProof=[],freshLight=[],freshDark=[],freshBoth=[],freshSingle=[];
 for(const id of available){
  const pair=keyOf(framework,id);sourcePairs.add(pair);const hasVideo=videoPairs.has(pair),hasStill=stillPairs.has(pair),src=snippets[id][key];
  if(hasVideo)recording.push(id);
  if(movingPairs.has(pair)){moving.push(id);if(hasStill)withBoth.push(id)}else if(hasStill)stillOnly.push(id);else withoutMedia.push(id);
  const light=freshKeys.has(pair+"/light"),dark=freshKeys.has(pair+"/dark");if(light)freshLight.push(id);if(dark)freshDark.push(id);if(light&&dark)freshBoth.push(id);else if(light||dark)freshSingle.push(id);
  if(src.copyValidation){assert.equal(src.copyValidation.sourceSha256,hash(src.code));assert.ok(src.source.includes("/blob/"+src.copyValidation.sourceCommit+"/"));copyValidated.push(id)}
  else withoutCopySdkProof.push(id);
 }
 assert.equal(available.length,moving.length+stillOnly.length+withoutMedia.length);
 assert.equal(available.length,copyValidated.length+withoutCopySdkProof.length);
 frameworks.push({framework,sourceBacked:available.length,recordingPairs:recording.length,legacyPrimaryRecordingPairs:recording.length,anyMovingPairs:moving.length,freshThemeRecordings:freshLight.length+freshDark.length,freshLightRecordings:freshLight.length,freshDarkRecordings:freshDark.length,freshBothThemePairs:freshBoth.length,freshSingleThemePairs:freshSingle.length,freshPendingBothThemePairs:available.length-freshBoth.length,stillOnlyPairs:stillOnly.length,stillRecordingOverlaps:withBoth.length,actualNativeVisualPairs:moving.length+stillOnly.length,noMediaPairs:withoutMedia.length,copySdkValidatedPairs:copyValidated.length,noCopySdkProofPairs:withoutCopySdkProof.length,stillOnlyComponents:stillOnly.sort(),withoutMediaComponents:withoutMedia.sort(),withoutCopySdkProofComponents:withoutCopySdkProof.sort(),freshBothThemeComponents:freshBoth.sort(),freshSingleThemeComponents:freshSingle.sort()});
}
for(const id of [...movingPairs,...stillPairs])assert.ok(sourcePairs.has(id),"Native evidence has no exact source-backed component pair: "+id);
const sum=k=>frameworks.reduce((n,v)=>n+v[k],0);
const totals=Object.fromEntries(["sourceBacked","recordingPairs","legacyPrimaryRecordingPairs","anyMovingPairs","freshThemeRecordings","freshLightRecordings","freshDarkRecordings","freshBothThemePairs","freshSingleThemePairs","freshPendingBothThemePairs","stillOnlyPairs","stillRecordingOverlaps","actualNativeVisualPairs","noMediaPairs","copySdkValidatedPairs","noCopySdkProofPairs"].map(k=>[k,sum(k)]));
assert.equal(totals.recordingPairs,videos.length);assert.equal(totals.freshThemeRecordings,fresh.length);assert.equal(totals.anyMovingPairs,movingPairs.size);assert.equal(totals.stillOnlyPairs+totals.stillRecordingOverlaps,stills.length);assert.equal(totals.sourceBacked,sourcePairs.size);
const result={schemaVersion:1,scope:"Count each source pair once. Legacy primary recordings and fresh actual light/dark recaptures are reported separately; prior legacy Light is never counted as fresh dual-theme completion. Any-moving pairs count the union of legacy and actual fresh recording pairs. Supplemental capture-state screenshots are evidence rather than additional primary gallery/source pairs. Still-only and still-recording overlaps are mutually defined by any-moving pairs. Source-copy SDK analysis/compilation is independent from native execution and does not establish every state, frame or platform parity.",catalogFamilies:ids.size,provenance:{catalogSha256:hash(catalogRaw),snippetsSha256:hash(snippetsRaw),nativeVideoManifestSha256:hash(videosRaw),nativeStillManifestSha256:hash(stillsRaw)},frameworks,totals};
await writeFile(new URL("native-coverage.json",publicRoot),JSON.stringify(result,null,2)+"\n");console.log("Source/native evidence coverage",JSON.stringify(totals));
