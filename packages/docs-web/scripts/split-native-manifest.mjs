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
assert.equal(all.size,canonical.videos.length);
for(const entry of canonical.videos)assert.ok(ids.includes(entry.componentId));
const write=async(relative,entries)=>{
 const raw=Buffer.from(JSON.stringify({schemaVersion:1,videos:entries}));
 const target=new URL(relative,root);await writeFile(target,raw);
 assert.deepEqual(JSON.parse(await readFile(target)).videos,entries);
 return raw.length;
};
await mkdir(new URL("components/",root),{recursive:true});await mkdir(new URL("frameworks/",root),{recursive:true});
const componentCounts=[],frameworkCounts=[];
let maxComponentBytes=0,maxFrameworkBytes=0;
for(const id of ids){
 assert.match(id,/^[a-z0-9]+(?:-[a-z0-9]+)*$/);
 const entries=canonical.videos.filter(v=>v.componentId===id);
 componentCounts.push(...entries.map(v=>v.framework+"/"+v.componentId));
 maxComponentBytes=Math.max(maxComponentBytes,await write("components/"+id+".json",entries));
}
for(const f of ["flutter","swiftui","kotlin"]){
 const entries=canonical.videos.filter(v=>v.framework===f);
 frameworkCounts.push(...entries.map(v=>v.framework+"/"+v.componentId));
 maxFrameworkBytes=Math.max(maxFrameworkBytes,await write("frameworks/"+f+".json",entries));
}
const keys=[...all.keys()].sort();
assert.deepEqual(componentCounts.sort(),keys);
assert.deepEqual(frameworkCounts.sort(),keys);
assert.deepEqual(await readFile(new URL("manifest.json",root)),canonicalRaw);
const stats={canonicalBytes:canonicalRaw.length,maxComponentManifestBytes:maxComponentBytes,maxFrameworkManifestBytes:maxFrameworkBytes,recordings:all.size,componentManifests:ids.length,frameworkManifests:3};
await writeFile(new URL("partition-stats.json",root),JSON.stringify(stats)+"\n");
console.log(JSON.stringify(stats));
