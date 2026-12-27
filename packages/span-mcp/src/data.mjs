import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';

export const packageRoot = fileURLToPath(new URL('../', import.meta.url));
export const repoRoot = path.resolve(packageRoot, '../..');
export const frameworks = Object.freeze({
  flutter: { title: 'Flutter', snippetKey: 'flutter', language: 'dart', catalogKey:'flutter',
    package:'span', install:'Local path dependency to packages/flutter, then import package:span/span.dart.',
    requirements:'Dart ^3.13.0 (actual pubspec constraint), Flutter 3.47.0 for the source project; no registry publication.',
    sourceDir:'packages/flutter', config:'packages/flutter/pubspec.yaml',
    setupCode:"dependencies:\n  span:\n    path: /absolute/path/to/span/packages/flutter",
    implementation:'packages/flutter/lib/span.dart',
    theme:'spanTheme(), SpanTokens.of(context)' },
  swiftui: { title:'SwiftUI', snippetKey:'swift', language:'swift', catalogKey:'swiftui',
    package:'SpanUI', install:'In Xcode add the local Swift package at packages/swift; link product SpanUI and import SpanUI.',
    requirements:'Swift tools 5.9; iOS 16+, macOS 13+ package target (mobile coverage does not establish macOS UI parity).',
    sourceDir:'packages/swift', config:'packages/swift/Package.swift',
    setupCode:'import SwiftUI\nimport SpanUI',
    implementation:'packages/swift/Sources/SpanUI',
    theme:'Use the package tokens and SwiftUI environment color scheme.' },
  kotlin: { title:'Kotlin / Jetpack Compose', snippetKey:'kotlin', language:'kotlin', catalogKey:'kotlin',
    package:'dev.span.ui', install:'Include the local packages/kotlin/span Gradle Android library module into your settings and depend on project(":span"). Import dev.span.ui.*.',
    requirements:'JDK 17, Android minSdk 24, compileSdk 35, Gradle 8.9, AGP 8.7.3, Kotlin 2.0.21, Compose BOM 2024.12.01 (source build configuration).',
    sourceDir:'packages/kotlin/span', config:'packages/kotlin/span/build.gradle.kts',
    setupCode:'// settings.gradle.kts\ninclude(":span")\nproject(":span").projectDir = file("/absolute/path/to/span/packages/kotlin/span")\n\n// app/build.gradle.kts\ndependencies {\n    implementation(project(":span"))\n    implementation("androidx.activity:activity-compose:1.10.0")\n}',
    implementation:'packages/kotlin/span/src/main/kotlin/dev/span/ui',
    theme:'SpanTheme { /* component content */ }' },
});
export const upstream = {
  hero: { repository:'https://github.com/heroui-inc/heroui-native', version:'1.1.2', commit:'13a45304e1996711ab0dc15f700d24d2027a5b6a', license:'Apache-2.0' },
  beui: { repository:'https://github.com/starc007/beui-native', version:'pinned public source', commit:'2398ef944a08417486b57e2882cb7d887a8b1c3e', license:'MIT' },
  heroWeb: { repository:'https://github.com/heroui-inc/heroui', version:'v3 source', commit:'ce26c59bbf674e0c54ae48342c4068bc4c158d49', license:'Apache-2.0' },
  beuiWeb: { repository:'https://github.com/starc007/ui-components', version:'pinned public source', commit:'0820a358bf817735809e2574f9477344df14665a', license:'MIT' }
};
export const baselineFamilies=Object.freeze({core:44,motion:62});
export const optionalFamilies=Object.freeze(["glass","advanced"]);
export const familyNames=Object.freeze([...Object.keys(baselineFamilies),...optionalFamilies]);
const own=(object,key)=>Object.hasOwn(object,key);
export const scope = 'Source-backed examples from the Span catalog; independent native adaptations. Source distribution only: not published to pub.dev, Swift package registry, Maven Central or npm. Catalog rendering and representative interactions do not establish exhaustive API, variant, pixel, frame, accessibility, or production parity. Copy checks use the exact file and launcher and measure a native layout. Recording evidence is tracked separately.';
export const hash = value => createHash('sha256').update(value).digest('hex');
export const readJson = async file => JSON.parse(await readFile(file, 'utf8'));
const sourceUrl = /^https:\/\/github\.com\/rsmp15\/span\/blob\/[a-f0-9]{40}\/packages\/(flutter|swift|kotlin)\/.+(?:#L\d+(?:-L\d+)?)?$/;
export const title = id => id.split('-').map(x => x === 'otp' ? 'OTP' : x[0].toUpperCase()+x.slice(1)).join(' ');

export async function buildSnapshot(root = repoRoot) {
  // The offline bundle loads its snapshot directly, without the docs checkout.
  const {exampleSetup} = await import('../../docs-web/src/example-setup.mjs');
  const raw = await readJson(path.join(root,'catalog/components.json'));
  const snippets = await readJson(path.join(root,'packages/docs-web/src/snippets.json'));
  const seen = new Set();
  const components = raw.components.map(c => {
    if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(c.id) || seen.has(c.id)) throw Error('Invalid/duplicate catalog ID: '+c.id);
    if (!familyNames.includes(c.family)) throw Error('Unknown family: '+c.family);
    seen.add(c.id);
    const examples = {};
    if(Object.keys(snippets[c.id]??{}).some(key=>!Object.values(frameworks).some(meta=>meta.snippetKey===key)))throw Error('Unknown framework example: '+c.id);
    for (const [f, meta] of Object.entries(frameworks)) {
      const item = snippets[c.id]?.[meta.snippetKey];
      if(!item){
        if(own(baselineFamilies,c.family)||c[meta.catalogKey])throw Error('Missing source-backed '+f+' example: '+c.id);
        continue;
      }
      const nativePath=f==="swiftui"?"swift":f;
      if (typeof item.code !== 'string' || !item.code.trim() || !sourceUrl.test(item.source)||!item.source.includes('/packages/'+nativePath+'/')) throw Error('Invalid source-backed '+f+' example: '+c.id);
      if(!own(baselineFamilies,c.family)){
        const v=item.verification;
        if(typeof c[meta.catalogKey]!=="string"||!c[meta.catalogKey].trim()||!v||typeof v.status!=="string"||!v.status.trim()||!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/.test(v.run)||!/^https:\/\/github\.com\/rsmp15\/span\/tree\/[a-f0-9]{40}\/packages\/(flutter|swift|kotlin)$/.test(v.packageSource)||!v.packageSource.includes('/tree/'+item.source.split('/blob/')[1].split('/')[0]+'/packages/'+nativePath)||typeof v.setup!=="string"||!v.setup.trim())throw Error('New '+f+' example lacks verified run, setup, or immutable package source: '+c.id);
      }
      if (item.implementation && !sourceUrl.test(item.implementation)) throw Error('Invalid implementation source: '+c.id);
      const copy=item.copyValidation;const kind={flutter:"flutter-analyze",swiftui:"ios-sdk-compile",kotlin:"android-compose-compile"}[f];
      if(copy&&(copy.kind!==kind||copy.sourceCommit!==item.source.split("/blob/")[1].split("/")[0]||copy.sourceSha256!==hash(item.code)||!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/.test(copy.run)||!(typeof copy.status==="string"&&copy.status.length>4)||(copy.job&&(!copy.job.match(/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/job\/\d+$/)||!copy.job.startsWith(copy.run+"/job/")))))throw Error("Copied-text SDK validation metadata mismatch: "+c.id+" "+f);
      const installation=exampleSetup(f,c.id,item);
      if(copy && (!copy.job || (f==="flutter" && !copy.iosJob) || !/^[0-9a-f]{40}$/.test(copy.consumerCommit) || copy.setupSha256!==hash(JSON.stringify(installation))))throw Error("Stale installation evidence for "+c.id+" "+f);
      if(copy?.iosJob && (f!=="flutter"||!/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+\/job\/\d+$/.test(copy.iosJob)))throw Error("Bad iOS consumer link for "+c.id+" "+f);
      examples[f] = { code:item.code, source:item.source, ...(item.implementation?{implementation:item.implementation}:{}), language:meta.language,
        verification:c[meta.catalogKey]??'not recorded', ...(copy?{copyValidation:copy}:{}),
        installation, packageSource:installation.packageSource, setup:installation.instruction,
        ...(item.verification?{verifiedRun:item.verification.run,verifiedStatus:item.verification.status}:{}), sha256:hash(item.code) };
    }
    if(Object.keys(examples).length===0)throw Error('No verified source available for '+c.id);
    const provenance=c.family==='motion'?upstream.beui:c.family==='core'?upstream.hero:{repository:'https://github.com/rsmp15/span',version:'Original Span native implementation',license:'Apache-2.0'};
    return { id:c.id,title:c.title??title(c.id),family:c.family,upstream:provenance,examples };
  });
  for(const [family,number] of Object.entries(baselineFamilies))if(components.filter(c=>c.family===family).length!==number)throw Error('Baseline family count changed: '+family);
  if(Object.keys(snippets).length!==components.length||Object.keys(snippets).some(id=>!seen.has(id)))throw Error('Catalog and native source IDs differ.');
  const recommendedFrameworks=Object.fromEntries(Object.entries(frameworks).map(([f,meta])=>{
    const additions=Object.entries(raw.additionalVerification??{}).map(([,family])=>family?.[f]).filter(Boolean);
    const verifiedRecommendation=raw.recommendedPackages?.[f];
    const explicit=verifiedRecommendation&&additions.some(v=>v.commit===verifiedRecommendation.commit&&v.run===verifiedRecommendation.run)&&/^[a-f0-9]{40}$/.test(verifiedRecommendation.commit)&&/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/.test(verifiedRecommendation.run)?verifiedRecommendation:null;
    const combined=explicit??(additions.length>=2&&additions.every(v=>v.commit===additions[0].commit&&v.run===additions[0].run)?additions[0]:null);
    const newer=f==="flutter"?raw.additionalVerification?.flutterCombinedPackage?.flutter:f==="kotlin"?raw.additionalVerification?.kotlinCombinedPackage?.kotlin:null;
    const related=newer&&/^[a-f0-9]{40}$/.test(newer.commit)&&/^https:\/\/github\.com\/rsmp15\/span\/actions\/runs\/\d+$/.test(newer.run)?{separateCombinedPackage:{revision:newer.commit,run:newer.run,scope:newer.scope,source:"https://github.com/rsmp15/span/tree/"+newer.commit+"/packages/"+f}}:{};
    return [f,combined?{...meta,...related,recommendedRevision:combined.commit,recommendedRun:combined.run,recommendedScope:combined.scope,recommendedCheckout:"git clone https://github.com/rsmp15/span.git\ncd span\ngit checkout "+combined.commit,recommendedPackageSource:"https://github.com/rsmp15/span/tree/"+combined.commit+"/packages/"+(f==="swiftui"?"swift":f)}:{...meta,...related}];
  }));
  let docsRevision;
  try { docsRevision=execFileSync('git',['-C',root,'rev-parse','HEAD'],{encoding:'utf8'}).trim(); } catch { docsRevision=null; }
  return { schemaVersion:1,docsRevision,catalogSha256:hash(await readFile(path.join(root,'catalog/components.json'))),
    snippetsSha256:hash(await readFile(path.join(root,'packages/docs-web/src/snippets.json'))),
    scope,upstream,frameworks:recommendedFrameworks,components,counts:{families:components.length,examples:components.reduce((n,c)=>n+Object.keys(c.examples).length,0),copyValidatedExamples:components.reduce((n,c)=>n+Object.values(c.examples).filter(e=>e.copyValidation).length,0),...Object.fromEntries(familyNames.map(f=>[f,components.filter(c=>c.family===f).length]))} };
}
export async function loadSnapshot() {
  // Prefer the packaged snapshot. Repository mode reads fixed project paths only.
  try { return await readJson(path.join(packageRoot,'snapshot.json')); }
  catch (e) { if (e.code!=='ENOENT') throw e; return buildSnapshot(); }
}
export const summary = c => ({ id:c.id,title:c.title,family:c.family,frameworks:Object.keys(c.examples),copyValidatedFrameworks:Object.entries(c.examples).filter(([,e])=>e.copyValidation).map(([f])=>f),verification:Object.fromEntries(Object.entries(c.examples).map(([f,v])=>[f,v.verification])) });
export function search(snapshot, query, family, limit=20) {
  const terms=query.toLowerCase().trim().split(/[^a-z0-9]+/).filter(Boolean);
  const score=c=>terms.reduce((n,t)=>n+(c.id===t?100:c.id.includes(t)?10:0),0);
  return snapshot.components.filter(c=>(!family||c.family===family)&&terms.every(t=>c.id.includes(t)))
    .sort((a,b)=>score(b)-score(a)||a.id.localeCompare(b.id)).slice(0,limit).map(summary);
}
