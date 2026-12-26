import {readFileSync,readdirSync,writeFileSync,existsSync,statSync} from "node:fs";
import {resolve,join} from "node:path";
const root=process.cwd(), lock=JSON.parse(readFileSync("package-lock.json","utf8"));
const rows=["Span docs-web third-party dependency notices","Generated from the exact installed npm lockfile. Includes production dependencies and their distributed license/notice files.",""];
for(const [path,entry] of Object.entries(lock.packages||{}).sort(([a],[b])=>a.localeCompare(b))){
  if(!path||entry.dev||!existsSync(join(root,path,"package.json")))continue;
  const dir=resolve(root,path), meta=JSON.parse(readFileSync(join(dir,"package.json"),"utf8"));
  const files=readdirSync(dir).filter(name=>/^(licen[sc]e|copying|notice|copyright)(?:[._-]|$)/i.test(name)&&statSync(join(dir,name)).isFile());
  rows.push("=".repeat(70),meta.name+"@"+meta.version,"Declared license: "+(typeof meta.license==="string"?meta.license:JSON.stringify(meta.license??entry.license??"Not declared")),"Installed path: "+path);
  if(files.length){for(const name of files)rows.push(name,readFileSync(join(dir,name),"utf8"))}else rows.push("No standalone license/notice file found in this installed package. Consult its package metadata and repository for its applicable terms.");
}
writeFileSync("public/THIRD_PARTY_NOTICES.txt",rows.join("\n")+"\n");
console.log("Wrote dependency notice containing",rows.filter(r=>r.startsWith("Declared license:")).length,"production package records.");