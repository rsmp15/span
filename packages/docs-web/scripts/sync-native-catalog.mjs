// Keep the package-local Turbopack JSON snapshot canonical with the repo catalog.
import {readFile,writeFile} from "node:fs/promises";
import assert from "node:assert/strict";
const root=JSON.parse(await readFile(new URL("../../../catalog/components.json",import.meta.url),"utf8"));
const snippets=JSON.parse(await readFile(new URL("../src/snippets.json",import.meta.url),"utf8"));
const keys=["id","title","family","flutter","swiftui","kotlin"];
const components=root.components.map(c=>Object.fromEntries(keys.filter(key=>c[key]!==undefined).map(key=>[key,c[key]])));
assert.equal(new Set(components.map(c=>c.id)).size,components.length);
assert.equal(Object.keys(snippets).length,components.length);
for(const c of components){
 assert.ok(snippets[c.id]);
 for(const f of ["flutter","swiftui","kotlin"])assert.equal(Boolean(c[f]),Boolean(snippets[c.id][f==="swiftui"?"swift":f]),c.id+" "+f+" source availability differs");
}
await writeFile(new URL("../src/catalog-metadata.json",import.meta.url),JSON.stringify({components},null,2)+"\n");
console.log("Synced "+components.length+" source-backed catalog family records into package-local metadata.");
