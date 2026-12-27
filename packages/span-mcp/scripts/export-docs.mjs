#!/usr/bin/env node
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { buildSnapshot, repoRoot, packageRoot, hash } from '../src/data.mjs';

const pos=process.argv.indexOf('--out');
if (pos!==-1&&!process.argv[pos+1]) throw Error('--out requires a directory');
const out=pos===-1?path.join(repoRoot,'packages/docs-web/public'):path.resolve(process.argv[pos+1]);
const snapshot=await buildSnapshot();
const files=new Map();
const docs=(name,body)=>files.set(name,Buffer.from(body.endsWith('\n')?body:body+'\n'));
const fence=(code,language)=>{
  const max=Math.max(2,...[...code.matchAll(/`+/g)].map(x=>x[0].length));
  const marker='`'.repeat(max+1);
  return marker+language+'\n'+code+(code.endsWith('\n')?'':'\n')+marker;
};
const base='https://github.com/rsmp15/span';
const source=(p)=>base+'/tree/'+(snapshot.docsRevision??'main')+'/'+p;
const esc=x=>String(x).replaceAll('|','\\|').replaceAll('\n',' ');
const licenseFiles=[
  ['LICENSE','LICENSE'],
  ['NOTICE','NOTICE'],
  ['licenses/beui-native-docs-MIT.txt','packages/docs-web/MOTION-LICENSE'],
  ['licenses/beui-native-flutter-MIT.txt','packages/flutter/MOTION-LICENSE'],
  ['licenses/beui-native-swiftui-MIT.txt','packages/swift/LICENSE-beui-MIT.txt'],
  ['licenses/beui-native-kotlin-MIT.txt','packages/kotlin/LICENSE.beui-MIT'],
  ['licenses/beui-web-MIT.txt','packages/docs-web/src/demos/motion-upstream/LICENSE'],
  ['licenses/flutter-file-selector-BSD.txt','packages/docs-web/LICENSE.flutter-file-selector-BSD'],
  ['licenses/fluid-glass-APACHE.txt','packages/docs-web/LICENSE.fluid-glass-APACHE'],
  ['licenses/fluid-glass-NOTICE.txt','packages/docs-web/NOTICE.fluid-glass'],
  ['licenses/fluid-glass-third-party.md','packages/docs-web/THIRD-PARTY.fluid-glass.md'],
  ['licenses/flutter-ui-BSD.txt','packages/docs-web/LICENSE.flutter-ui-BSD']
];
for(const [target,p] of licenseFiles) files.set('docs/'+target,await readFile(path.join(repoRoot,p)));
const metadata={
  schemaVersion:1,docsRevision:snapshot.docsRevision,catalogSha256:snapshot.catalogSha256,snippetsSha256:snapshot.snippetsSha256,
  counts:snapshot.counts,upstream:snapshot.upstream,frameworks:snapshot.frameworks,
  scope:snapshot.scope,
  nativeCoverage:'/native-coverage.json',nativeCoverageSchema:'/native-coverage.schema.json',
  licenseDistribution:'Root Apache-2.0 and complete applicable Apache/MIT/BSD license and attribution notices included. The export contains documentation and source-backed native examples only, not upstream videos, Pro material, user-supplied assets, device bezels, commercial content, or runtime library dependencies. No assertion about ownership or license of any user-provided asset.',
  licenseFiles:licenseFiles.map(([p,sourcePath])=>({path:'/docs/'+p,sourcePath,sha256:hash(files.get('docs/'+p))})),
  mcp:{name:'span-local-docs',version:'0.1.0',sdk:'@modelcontextprotocol/sdk@1.32.0',transport:'stdio',distribution:'/mcp/span-mcp.zip',publishedToRegistry:false,license:'Apache-2.0'}
};
metadata.performance={currentSiteBuildEvidence:'/native-videos/format-benchmark-current.json',currentSiteBuildProvenance:'/native-videos/format-benchmark-current-meta.json',currentSiteBuildProvenanceSchema:'/native-videos/format-benchmark-current-meta.schema.json',reviewedSourceRun:"https://github.com/rsmp15/span/actions/runs/52002007341",reviewedBenchmarkSha256:"6546e6ad4a0e2177f6d273668e14f8f0c1c1c6af18daa15e0e765f4b064bf4d0",revisedSourceRun:"https://github.com/rsmp15/span/actions/runs/52013158261",revisedBenchmarkSha256:"1215fd6a08d5b096592b390ade3c7a3ecfd177b1bd53f49b88c7c829c3dba448",latestReviewedSourceRun:"https://github.com/rsmp15/span/actions/runs/52028393129",latestReviewedBenchmarkSha256:"7a0670309ac986aa725e3bafde194b03a846989969d41c1e6ff9d5225217d2fd",latestReviewedBenchmarkProvenanceSha256:"c8d010f2ab9af175f61b4b4df8f99adaa33c02d7d16f6489c3298ecb2b954348",benchmarkScriptSha256:"59777d26f4655ef752873dfdcca33ddaad22739853ddb9cf7d72db33cc130931"};
docs('docs/manifest.json',JSON.stringify(metadata,null,2));
const performanceBenchmark=await readFile(path.join(repoRoot,"packages/docs-web/public/native-videos/format-benchmark-reviewed.json"));
if(hash(performanceBenchmark)!==metadata.performance.reviewedBenchmarkSha256)throw Error("Reviewed benchmark evidence digest changed");
files.set("docs/native-format-benchmark.json",performanceBenchmark);
const revisedBenchmark=await readFile(path.join(repoRoot,"packages/docs-web/public/native-videos/format-benchmark-reviewed-revised.json"));
if(hash(revisedBenchmark)!==metadata.performance.revisedBenchmarkSha256)throw Error("Revised reviewed benchmark evidence digest changed");
files.set("docs/native-format-benchmark-revised.json",revisedBenchmark);
const latestBenchmark=await readFile(path.join(repoRoot,"packages/docs-web/public/native-videos/format-benchmark-reviewed-kotlin8.json"));
const latestBenchmarkMeta=await readFile(path.join(repoRoot,"packages/docs-web/public/native-videos/format-benchmark-reviewed-kotlin8-meta.json"));
if(hash(latestBenchmark)!==metadata.performance.latestReviewedBenchmarkSha256||hash(latestBenchmarkMeta)!==metadata.performance.latestReviewedBenchmarkProvenanceSha256)throw Error("Latest reviewed benchmark evidence digest changed");
files.set("docs/native-format-benchmark-kotlin8.json",latestBenchmark);
files.set("docs/native-format-benchmark-kotlin8-meta.json",latestBenchmarkMeta);
docs("docs/performance.md","# Span native media performance\n\nSpan retains actual native platform recordings. The component catalog requests the selected framework's compact verified metadata; details request only their component metadata. Native video and WebP derivatives are loaded on demand; unverified or unavailable footage is never substituted as genuine native playback.\n\n## Current source-matched controlled benchmark\n\nThe verified website build publishes [current lab evidence JSON](/native-videos/format-benchmark-current.json) and [exact source hashes, setup and medians](/native-videos/format-benchmark-current-meta.json). The metadata states whether all nine actual clips and setup matched an earlier exact reviewed run or whether the current build measured the pilot again. These files are generated by the verified site media build, not synthesized by the source-only MCP export. They are controlled lab results, not production speed predictions.\n\n## Reviewed historical format benchmark\n\nExact verified source run: https://github.com/rsmp15/span/actions/runs/52002007341 (December 26, 2026). Raw evidence: [format benchmark JSON](native-format-benchmark.json); SHA-256 `6546e6ad4a0e2177f6d273668e14f8f0c1c1c6af18daa15e0e765f4b064bf4d0`.\n\nNine real native recordings from Flutter, Kotlin and SwiftUI, at 8fps comparison samples with the same resolution and duration within each clip, in cold-cache headless Chromium under 80ms RTT and 1.5Mbps downlink. Median of per-clip medians:\n\n| Format | Median size (bytes) | Median first-frame time (ms) |\n|---|---:|---:|\n| H.264 MP4 | 10808 | 151 |\n| WebM VP9 | 8208 | 136 |\n| Animated WebP | 10186 | 138 |\n| GIF | 34548 | 275 |\n\n## Revised-source controlled lab measurement\n\nExact successful run: https://github.com/rsmp15/span/actions/runs/52013158261 (December 26, 2026 UTC). Raw [revised benchmark JSON](native-format-benchmark-revised.json); SHA-256 `1215fd6a08d5b096592b390ade3c7a3ecfd177b1bd53f49b88c7c829c3dba448`. Same nine source IDs, 8fps and measured Chromium cold-cache 80ms RTT/1.5Mbps downlink. Median of per-clip medians:\n\n| Format | Median size (bytes) | Median first-frame time (ms) |\n|---|---:|---:|\n| H.264 MP4 | 11496 | 151 |\n| WebM VP9 | 9119 | 138 |\n| Animated WebP | 10448 | 145 |\n| GIF | 39743 | 298 |\n\n## Latest source-matched controlled lab measurement\n\nExact successful run: https://github.com/rsmp15/span/actions/runs/52028393129 (December 27, 2026 00:06 UTC). [Raw exact evidence](native-format-benchmark-kotlin8.json) and [source hashes, setup, per-format medians and measurement provenance](native-format-benchmark-kotlin8-meta.json). Raw evidence SHA-256 `7a0670309ac986aa725e3bafde194b03a846989969d41c1e6ff9d5225217d2fd`. Same nine source IDs, controlled 8fps, 80ms RTT / 1.5Mbps downlink / 750kbps uplink cold-cache Chromium. Median of per-clip medians:\n\n| Format | Median size (bytes) | Median first-frame time (ms) |\n|---|---:|---:|\n| H.264 MP4 | 11496 | 151 |\n| WebM VP9 | 8634 | 134 |\n| Animated WebP | 10186 | 136 |\n| GIF | 39743 | 296 |\n\nThese are historical controlled nine-clip pilot measurements, not predictions for every device/network, full-resolution capture or production host. Reuse only when all nine current source digests and controlled setup match; otherwise measure again. GIF is not used. WebP is a lightweight, lazily loaded hover thumbnail, while native H.264 remains canonical and downloadable; actual full WebM compatibility alternatives are qualified by real source duration, geometry and SSIM requirements. Source hashes identify the exact nine measured clips; changed pilot source hashes require a new measurement rather than treating these numbers as current.\n\n## Static native still gallery previews\n\nActual source screenshots retain their original PNG bytes for detail and download. Gallery previews are smaller checksum-bound static WebP derivatives verified against scaled original pixels; they never animate or substitute footage. The site publishes [actual still transfer byte statistics](/native-stills/thumbnail-stats.json), [still provenance manifest](/native-stills/manifest.json) and [schema](/native-stills/manifest.schema.json). These are asset transfer sizes, not predicted production network speed.\n\nReduced-motion controls and actual media seeking are respected. Original native pixels are not fabricated or interpolated.\n");
const licenseNote='Licensing: see [Apache-2.0](../LICENSE), [NOTICE](../NOTICE), '+ '[beUI Native MIT](../licenses/beui-native-docs-MIT.txt). No user-supplied assets are included or relicensed. Flutter Advanced attachment example uses the Flutter team’s BSD-3-Clause [file_selector 1.1.0](../licenses/flutter-file-selector-BSD.txt); the original Advanced package itself is Flutter SDK-only. Separate Flutter Glass source uses Apache-2.0 [FluidGlass 0.6.1](../licenses/fluid-glass-APACHE.txt), [NOTICE](../licenses/fluid-glass-NOTICE.txt), [third-party notices](../licenses/fluid-glass-third-party.md), and Flutter Authors’ [UI BSD license](../licenses/flutter-ui-BSD.txt). Native Flutter Glass public evidence is actual Android translucent fallback only.';
const fullSections=[files.get("docs/performance.md").toString("utf8")];
for(const [f,meta] of Object.entries(snapshot.frameworks)){
  const start=[
    '# Getting started with Span '+meta.title,
    meta.requirements,meta.install,
    ...(meta.recommendedRevision?['Combined native package verified at '+meta.recommendedRevision+'. Source: '+meta.recommendedPackageSource+' · Verification: '+meta.recommendedRun+'.',meta.recommendedScope??'',fence(meta.recommendedCheckout,'bash')]:[]),
    ...(f==='flutter'?['## Separate Flutter Glass source setup','The exact reviewed Android fallback source checkout is 7325d052d5aacc8fddd6694e2569d80f95f0abf5. Source: https://github.com/rsmp15/span/tree/7325d052d5aacc8fddd6694e2569d80f95f0abf5/packages/flutter. Seven actual raw clips and five actual after stills show only translucent fallback, not optical or iOS proof.',fence('git clone https://github.com/rsmp15/span.git\ncd span\ngit checkout 7325d052d5aacc8fddd6694e2569d80f95f0abf5','bash'),'Use pinned FluidGlass 0.6.1; call WidgetsFlutterBinding.ensureInitialized() and await initializeSpanGlass() before runApp. SpanGlassStage with GlassQuality.plain reproduces the reviewed fallback.','Separate newer combined 133-family source package: e532cffc082590370ba18e4871966a3036614760; source https://github.com/rsmp15/span/tree/e532cffc082590370ba18e4871966a3036614760/packages/flutter. Native verification run https://github.com/rsmp15/span/actions/runs/52018908399. Per-component media and excerpts retain their own exact source revisions; the newer combined package does not relabel old captures.']:[]),
    ...(f==='swiftui'?['## Separate SwiftUI system Liquid Glass source setup','Actual native system Glass source: be21082fcac0b236d76fd8718e3a8f8776a8e91d; https://github.com/rsmp15/span/tree/be21082fcac0b236d76fd8718e3a8f8776a8e91d/packages/swift. Exact Xcode26.2 / iPhone16 Pro iOS26.2 simulator native action/navigation and twelve baseline screenshot verification: https://github.com/rsmp15/span/actions/runs/52019258301. These attachments are genuine baseline stills, not recordings. Separate actual native capture of the unchanged be21082f implementation run52024403814 and qualified exact native sample/browser playback run52031136441 provide 11 actual moving previews; Morphing Controls remains still-only. Original native MOV is preserved and compatible MP4 changes only container metadata; exact raw pixels, encoded packets and PTS/DTS unchanged. No artificial hold.',fence('git clone https://github.com/rsmp15/span.git\ncd span\ngit checkout be21082fcac0b236d76fd8718e3a8f8776a8e91d','bash'),'Use public glassEffect and GlassEffectContainer only on iOS26/macOS26 with Swift compiler >=6.2. Older OS/SDK use labeled Material and standard-control fallback. Actual native evidence is iOS26.2 simulator only, not macOS, physical-device or universal pixel/frame parity.']:[]),
    ...(f==='kotlin'?['## Separate latest combined Kotlin native source','The newer complete 133-family package is c455b963ac5ed5921b2c4d0840d1948813356ad2; source https://github.com/rsmp15/span/tree/c455b963ac5ed5921b2c4d0840d1948813356ad2/packages/kotlin, actual full native verification https://github.com/rsmp15/span/actions/runs/52024889182. Individual published source snippets and capture media retain their own immutable older source revisions; the newer setup does not re-pin or imply every old copy matches the newest package.',fence('git clone https://github.com/rsmp15/span.git\ncd span\ngit checkout c455b963ac5ed5921b2c4d0840d1948813356ad2','bash')]:[]),
    fence(meta.setupCode,f==='flutter'?'yaml':meta.language),
    'Source: ['+meta.config+']('+source(meta.config)+').',
    'Use '+meta.theme,
    'The source package is not a published registry package; obtain an authorized checkout of the Span repository first.',
    snapshot.scope,licenseNote
  ].join('\n\n');
  docs('docs/'+f+'/getting-started.md',start);
  const impl=[
    '# Span '+meta.title+' implementation',
    'Public package: `'+meta.package+'`',
    'Source package: ['+meta.sourceDir+']('+source(meta.sourceDir)+').',
    'Implementation: ['+meta.implementation+']('+source(meta.implementation)+').',
    'Theme setup: '+meta.theme,
    'Build configuration: ['+meta.config+']('+source(meta.config)+').',
    'Use actual example source and its verification label; never infer exhaustive API or animation parity from a rendered catalog. The verified site build exports [source, recording, still-only, no-media and independent copy-SDK coverage](/native-coverage.json); source-only exports do not fabricate native media counts.',
    snapshot.scope,licenseNote
  ].join('\n\n');
  docs('docs/'+f+'/implementation.md',impl);
  fullSections.push(start,impl);
  for(const c of snapshot.components){
    const ex=c.examples[f];
    if(!ex)continue;
    const install=ex.installation;
    const md=[
      '# '+c.title+' — '+meta.title,
      'Component ID: `'+c.id+'` · Family: '+c.family+' · Historical catalog verification: `'+ex.verification+'`',
      '[Getting started](getting-started.md) · [Implementation](implementation.md)',
      '## Install this example',
      install.requirements,
      'Use [this package revision]('+install.packageSource+') for the example below. The general framework guide may use a different revision.',
      install.instruction,
      ...(install.note?[install.note]:[]),
      ...(f==='flutter' && c.family==='glass'?['Flutter 3.47.0 reports this opt-out as deprecated. Use it only for the emulator debug session. Keep production manifests unchanged.']:[]),
      ...install.steps.flatMap(step=>['### '+step.label,fence(step.code,step.language)]),
      '## '+install.fileName,
      'The launcher above calls `'+install.entryPoint+'`. Copy this entire source file.',
      fence(ex.code,ex.language),
      '## Source / provenance',
      '- Example source: '+ex.source,
      ...(ex.implementation?['- Implementation source: '+ex.implementation]:[]),
      '- Example SHA-256: `'+ex.sha256+'`',
      ...(ex.copyValidation?['- Exact copied source SDK validation: '+ex.copyValidation.status,'- Copied text SHA-256: `'+ex.copyValidation.sourceSha256+'`','- [Tested consumer source](https://github.com/rsmp15/span/tree/'+ex.copyValidation.consumerCommit+')','- Actual SDK validation evidence: '+(ex.copyValidation.job??ex.copyValidation.run),...(ex.copyValidation.iosJob?['- iOS consumer evidence: '+ex.copyValidation.iosJob]:[]),...(ex.copyValidation.setupSha256?['- Installation SHA-256: `'+ex.copyValidation.setupSha256+'`']:[]),'Native recording evidence is tracked separately.']:[]),
      '- Reference: '+c.upstream.repository+(c.upstream.commit?'/tree/'+c.upstream.commit:'')+' ('+c.upstream.license+')',
      ...(ex.verifiedRun?['- Exact verification run: '+ex.verifiedRun,'- Catalog verification scope: '+ex.verifiedStatus,'- Pinned package source: '+ex.packageSource]:[]),
      snapshot.scope,licenseNote
    ].join('\n\n');
    docs('docs/'+f+'/'+c.id+'.md',md);
    fullSections.push(md);
  }
}
const fwLinks=Object.entries(snapshot.frameworks).map(([f,m])=>'- ['+m.title+' setup](/docs/'+f+'/getting-started.md) · [Implementation](/docs/'+f+'/implementation.md)');
const index=['# Span developer documentation','> Native Flutter, SwiftUI and Kotlin Compose component source. '+snapshot.counts.families+' families, '+snapshot.counts.examples+' source-backed examples. '+snapshot.counts.copyValidatedExamples+' copied text examples have separate exact SDK validation evidence.','## Framework setup',...fwLinks,'## Machine-readable documentation','- [All component links](/llms-components.txt)','- [All full examples](/llms-full.txt)','- [Usage patterns](/llms-patterns.txt)','- [Design tokens and principles](/DESIGN.md)','- [Native media performance and exact reviewed benchmark](/docs/performance.md)','- [Manifest and attribution](/docs/manifest.json)','- [Read-only local MCP server ZIP](/mcp/span-mcp.zip)','- [Root license](/docs/LICENSE) · [NOTICE](/docs/NOTICE)',snapshot.scope].join('\n\n');
docs('llms.txt',index);
docs('llms-components.txt',['# Span component index',snapshot.counts.families+' distinct native families. Every linked file contains its exact source-backed snippet and verification/provenance. Unavailable framework examples are not linked.','| Component | Family | Flutter | SwiftUI | Kotlin |','|---|---|---|---|---|',...snapshot.components.map(c=>'| '+esc(c.id)+' | '+c.family+' | '+Object.keys(snapshot.frameworks).map(f=>c.examples[f]?'['+snapshot.frameworks[f].title+'](/docs/'+f+'/'+c.id+'.md)':'Not available').join(' | ')+' |'),snapshot.scope].join('\n'));
const patterns=[
 ['Theme and semantic color',['button','surface','chip']],
 ['State and controlled forms',['checkbox','switch','text-field','radio-group','input-otp']],
 ['Overlays and accessibility',['dialog','bottom-sheet','menu','popover','toast']],
 ['Motion and local interaction',['accordion','motion-add-to-cart','motion-bouncy-accordion','motion-checkbox']]
];
docs('llms-patterns.txt',['# Span source-backed usage patterns','Use the native framework setup for the target app. These links are actual catalog examples, not generated hypothetical APIs.',...patterns.flatMap(([label,ids])=>['## '+label,...ids.map(id=>'- '+id+': '+Object.keys(snapshot.frameworks).map(f=>'['+snapshot.frameworks[f].title+'](/docs/'+f+'/'+id+'.md)').join(' · '))]),snapshot.scope].join('\n\n'));
docs('DESIGN.md',[
 '# Span design system','Independent native interpretation of the HeroUI Native semantic design language with public MIT beUI motion families. Not a claim of official upstream branding or complete animation parity.',
 '## Semantic token sources',
 '- Flutter: ['+'packages/flutter/lib/src/tokens.dart'+']('+source('packages/flutter/lib/src/tokens.dart')+').',
 '- Kotlin: ['+'SpanTheme.kt'+']('+source('packages/kotlin/span/src/main/kotlin/dev/span/ui/SpanTheme.kt')+').',
 '- SwiftUI: [SpanUI implementation]('+source('packages/swift/Sources/SpanUI')+').',
 'The baseline Flutter and Compose implementation uses accent #0485F7, light background #F5F5F5, dark background #060607, light foreground #18181B, dark foreground #FCFCFC. Consult each native source for its own current values, geometry and environment handling.',
 'Prefer platform-native state, semantic colors, accessibility labels, and supported motion settings. Respect reduced-motion preferences. Do not fabricate screenshots, API variants, frame parity or physical-device evidence from static docs.',
 '## Themes and setup',...fwLinks,
 '## Licensing / distribution','[Root Apache-2.0](/docs/LICENSE) · [NOTICE](/docs/NOTICE) · [Manifest and MIT notices](/docs/manifest.json). This applies to distributed source/docs as described; no user-provided device bezel or other user asset is included or assigned a license.',
 snapshot.scope
].join('\n\n'));
docs('llms-full.txt',['# Span full source-backed documentation',snapshot.scope,...fullSections].join('\n\n---\n\n'));
const bundle=new Map();
for(const p of ['package.json','README.md','src/data.mjs','src/server.mjs'])
  bundle.set('span-mcp/'+p,await readFile(path.join(packageRoot,p)));
bundle.set('span-mcp/snapshot.json',Buffer.from(JSON.stringify(snapshot,null,2)+'\n'));
for(const [p,body] of files) bundle.set('span-mcp/'+p,body);
bundle.set('span-mcp/LICENSE',files.get('docs/LICENSE'));
bundle.set('span-mcp/NOTICE',files.get('docs/NOTICE'));
for(const [p] of licenseFiles.slice(2)) bundle.set('span-mcp/'+p,files.get('docs/'+p));

// Deterministic ZIP store (no external process, compression dependency or
// network; UTF-8 names, fixed DOS date, validated bounded generated filenames).
const table=Uint32Array.from({length:256},(_,i)=>{let c=i;for(let j=0;j<8;j++)c=(c&1)?0xedb88320^(c>>>1):c>>>1;return c>>>0;});
const crc32=b=>{let c=0xffffffff;for(const v of b)c=table[(c^v)&255]^(c>>>8);return (c^0xffffffff)>>>0;};
function zip(entries){
  const chunks=[],central=[];let offset=0;
  for(const [n,b] of [...entries].sort(([a],[b])=>a.localeCompare(b))){
    const name=Buffer.from(n),crc=crc32(b);
    const h=Buffer.alloc(30);h.writeUInt32LE(0x04034b50);h.writeUInt16LE(20,4);h.writeUInt16LE(0x800,6);h.writeUInt16LE(33,12);h.writeUInt32LE(crc,14);h.writeUInt32LE(b.length,18);h.writeUInt32LE(b.length,22);h.writeUInt16LE(name.length,26);
    chunks.push(h,name,b);
    const d=Buffer.alloc(46);d.writeUInt32LE(0x02014b50);d.writeUInt16LE(20,4);d.writeUInt16LE(20,6);d.writeUInt16LE(0x800,8);d.writeUInt16LE(33,14);d.writeUInt32LE(crc,16);d.writeUInt32LE(b.length,20);d.writeUInt32LE(b.length,24);d.writeUInt16LE(name.length,28);d.writeUInt32LE(offset,42);
    central.push(d,name);offset+=h.length+name.length+b.length;
  }
  const directory=Buffer.concat(central);const end=Buffer.alloc(22);end.writeUInt32LE(0x06054b50);end.writeUInt16LE(entries.size,8);end.writeUInt16LE(entries.size,10);end.writeUInt32LE(directory.length,12);end.writeUInt32LE(offset,16);
  return Buffer.concat([...chunks,directory,end]);
}
files.set('mcp/span-mcp.zip',zip(bundle));
for(const [rel,data] of files){
  const target=path.join(out,rel);await mkdir(path.dirname(target),{recursive:true});await writeFile(target,data);
}
console.log(JSON.stringify({out,files:files.size,components:snapshot.components.length,examples:snapshot.counts.examples,bundleBytes:files.get('mcp/span-mcp.zip').length,docsRevision:snapshot.docsRevision}));
