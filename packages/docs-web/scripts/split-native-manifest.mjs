// Build exact, compact metadata partitions from the checksum-validated canonical manifest.
// No new recording entries or altered capture data are introduced.
import {readFile,writeFile,mkdir} from "node:fs/promises";
import assert from "node:assert/strict";
const root=new URL("../public/native-videos/",import.meta.url);
const canonicalRaw=await readFile(new URL("manifest.json",root));
const canonical=JSON.parse(canonicalRaw);
const catalog=JSON.parse(await readFile(new URL("../../../catalog/components.json",import.meta.url),"utf8"));
assert.equal(canonical.schemaVersion,1);
const ids=catalog.components.map(c=>c.id);
assert.equal(new Set(ids).size,ids.length);
const all=new Map(canonical.videos.map(v=>[v.framework+"/"+v.componentId,v]));
const fresh=canonical.themeVideos??[],themeKey=v=>v.framework+"/"+v.componentId+"/"+v.theme;
assert.equal(new Set(fresh.map(themeKey)).size,fresh.length);
assert.equal(all.size,canonical.videos.length);
for(const entry of [...canonical.videos,...fresh])assert.ok(ids.includes(entry.componentId));
const write=async(relative,entries,themeEntries)=>{
 const raw=Buffer.from(JSON.stringify({schemaVersion:1,videos:entries,themeVideos:themeEntries}));
 const target=new URL(relative,root);await writeFile(target,raw);
 const actual=JSON.parse(await readFile(target));assert.deepEqual(actual.videos,entries);assert.deepEqual(actual.themeVideos,themeEntries);
 return raw.length;
};
await mkdir(new URL("components/",root),{recursive:true});await mkdir(new URL("frameworks/",root),{recursive:true});
const componentCounts=[],frameworkCounts=[],componentThemeCounts=[],frameworkThemeCounts=[];
let maxComponentBytes=0,maxFrameworkBytes=0;
for(const id of ids){
 assert.match(id,/^[a-z0-9]+(?:-[a-z0-9]+)*$/);
 const entries=canonical.videos.filter(v=>v.componentId===id);
 componentCounts.push(...entries.map(v=>v.framework+"/"+v.componentId));
 const themeEntries=fresh.filter(v=>v.componentId===id);componentThemeCounts.push(...themeEntries.map(themeKey));maxComponentBytes=Math.max(maxComponentBytes,await write("components/"+id+".json",entries,themeEntries));
}
for(const f of ["flutter","swiftui","kotlin"]){
 const entries=canonical.videos.filter(v=>v.framework===f);
 frameworkCounts.push(...entries.map(v=>v.framework+"/"+v.componentId));
 const themeEntries=fresh.filter(v=>v.framework===f);frameworkThemeCounts.push(...themeEntries.map(themeKey));maxFrameworkBytes=Math.max(maxFrameworkBytes,await write("frameworks/"+f+".json",entries,themeEntries));
}
const keys=[...all.keys()].sort();
assert.deepEqual(componentCounts.sort(),keys);
assert.deepEqual(frameworkCounts.sort(),keys);
assert.deepEqual(componentThemeCounts.sort(),fresh.map(themeKey).sort());assert.deepEqual(frameworkThemeCounts.sort(),fresh.map(themeKey).sort());
assert.deepEqual(await readFile(new URL("manifest.json",root)),canonicalRaw);
const stats={canonicalBytes:canonicalRaw.length,maxComponentManifestBytes:maxComponentBytes,maxFrameworkManifestBytes:maxFrameworkBytes,recordings:all.size,freshThemeRecordings:fresh.length,componentManifests:ids.length,frameworkManifests:3};
await writeFile(new URL("partition-stats.json",root),JSON.stringify(stats)+"\n");
console.log(JSON.stringify(stats));
