"use client";
// Span developer pages. Installation commands pin the verified source revisions, not published registries.
import {useEffect,useState} from "react";
import {PageActions} from "./components/page-actions";
import {catalogCount} from "./catalog";
import {DocsTitle,DocsDescription,DocsBody} from "./components/notebook/page";

export type GuideId="landing"|"flutter"|"swiftui"|"kotlin"|"implementation"|"performance"|"mcp"|"licenses";
export const guideIds=new Set<string>(["landing","flutter","swiftui","kotlin","implementation","performance","mcp","licenses"]);
export const frameworkGuides={
flutter:{title:"Flutter",pin:"c7d34cb5b29e38c8c4950bab05ed789392211970",path:"packages/flutter",requirements:"Verified with Flutter 3.47.0 and Dart SDK ^3.13.0. For Android or iOS, configure the matching Flutter toolchain.",install:`# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  span:
    git:
      url: https://github.com/rsmp15/span.git
      ref: c7d34cb5b29e38c8c4950bab05ed789392211970
      path: packages/flutter

# Terminal
flutter pub get`,example:`import 'package:flutter/material.dart';
import 'package:span/span.dart';

void main() => runApp(MaterialApp(
  theme: spanTheme(),
  home: Scaffold(body: Center(
    child: SpanButton(label: 'Get started', onPressed: () {}),
  )),
));`},
swiftui:{title:"SwiftUI",pin:"a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da",path:"packages/swift",requirements:"Xcode with Swift 5.9 or newer; iOS 16+ or macOS 13+.",install:`git clone https://github.com/rsmp15/span.git
cd span
git checkout a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da
# In Xcode: File > Add Package Dependencies > Add Local
# Select packages/swift; add SpanUI to your target.`,example:`import SwiftUI
import SpanUI

struct ContentView: View {
  var body: some View {
    SpanButton(action: {}) {
      Text("Get started")
    }
  }
}`},
kotlin:{title:"Kotlin Compose",pin:"095619657e967583a49a598ad53a7fd7f428cdd6",path:"packages/kotlin",requirements:"JDK 17, Android SDK 35, Gradle 8.9, AGP 8.7.3, Kotlin and Compose plugin 2.0.21. Minimum API 24.",install:`git clone https://github.com/rsmp15/span.git
cd span
git checkout 095619657e967583a49a598ad53a7fd7f428cdd6

// Consumer settings.gradle.kts (adjust path to your clone)
include(":span")
project(":span").projectDir = file("../span/packages/kotlin/span")

// app/build.gradle.kts dependencies
implementation(project(":span"))`,example:`import dev.span.ui.SpanTheme
import dev.span.ui.SpanButton
import androidx.compose.material3.Text

// Inside your ComponentActivity.onCreate:
setContent {
  SpanTheme {
    SpanButton(onClick = {}) { Text("Get started") }
  }
}`}
} as const;
function CopyBlock({code,label}:{code:string;label:string}){
const [status,setStatus]=useState("");
return <div className="span-code guide-code"><div className="guide-code-header"><span>{label}</span><button type="button" className="docs-pill docs-pill-segment h-7 px-3 text-xs" onClick={async()=>{try{await navigator.clipboard.writeText(code);setStatus("Copied");}catch{setStatus("Select text to copy");}}}>{status||"Copy"}</button></div><pre><code>{code}</code></pre></div>;
}
export function LandingIntro(){return <section id="welcome" className="span-landing"><span className="span-eyebrow">OPEN SOURCE · NATIVE UI</span><h2>Build once in spirit. Native by design.</h2><p>{catalogCount} component families. Three native libraries. Explore real device recordings, use source-backed examples and keep control of your code.</p><div className="span-landing-actions"><a className="span-primary-link" href="#components">Browse components</a><a className="docs-pill docs-pill-segment px-4 h-9" href="?guide=flutter">Get started</a></div><div className="span-framework-links">{Object.entries(frameworkGuides).map(([id,g])=><a key={id} href={"?guide="+id}><strong>{g.title}</strong><span>Installation & usage →</span></a>)}</div></section>;}
type PartitionStats={canonicalBytes:number;maxComponentManifestBytes:number;maxFrameworkManifestBytes:number;recordings:number};
type StillThumbStats={originalBytes:number;galleryBytes:number;stillCount:number;optimizedCount:number};
function MediaPerformance(){
 const [stats,setStats]=useState<PartitionStats|null>(null);
 const [stillStats,setStillStats]=useState<StillThumbStats|null>(null);
 useEffect(()=>{const c=new AbortController();fetch("./native-stills/thumbnail-stats.json",{signal:c.signal}).then(r=>{if(!r.ok)throw Error("Unavailable");return r.json()}).then(s=>setStillStats(s)).catch(()=>{});return()=>c.abort();},[]);
 useEffect(()=>{const c=new AbortController();fetch("./native-videos/partition-stats.json",{signal:c.signal}).then(r=>{if(!r.ok)throw Error("Unavailable");return r.json()}).then(s=>setStats(s)).catch(()=>{});return()=>c.abort();},[]);
 return <><DocsTitle>Media performance</DocsTitle><DocsDescription>Deliver real native screen recordings without loading the whole catalog at once.</DocsDescription><DocsBody>
  <PageActions title="Media performance" framework="native" markdown="./docs/performance.md"/>
  <section id="delivery"><h2>On-demand delivery</h2><p>The overview loads metadata for only the selected framework. A detail page requests just that component's exact verified metadata. Motion thumbnails are loaded only when visible, moving only on hover or keyboard focus, while the full native recording is loaded for the selected component.</p>
  {stats&&<div className="span-framework-links" data-media-manifest-stats><article><strong>{(stats.maxComponentManifestBytes/1024).toFixed(1)} KiB</strong><span>Largest component metadata file</span></article><article><strong>{(stats.maxFrameworkManifestBytes/1024).toFixed(1)} KiB</strong><span>Largest framework metadata file</span></article><article><strong>{(stats.canonicalBytes/1024).toFixed(1)} KiB</strong><span>Complete canonical metadata ({stats.recordings} recordings)</span></article></div>}
  {stillStats&&<div data-native-still-delivery><h3>Static gallery stills</h3><p>{stillStats.optimizedCount} of {stillStats.stillCount} actual native screenshots have smaller verified static WebP gallery previews. Total original screenshot bytes: {stillStats.originalBytes.toLocaleString()}; gallery image bytes: {stillStats.galleryBytes.toLocaleString()} ({stillStats.originalBytes>0?Math.max(0,100*(1-stillStats.galleryBytes/stillStats.originalBytes)).toFixed(1):"0"}% fewer bytes if all are loaded). Only visible gallery images load; the exact original PNG remains the full detail and download. This is measured asset transfer size, not production network or device speed.</p><div className="span-link-row"><a href="./native-stills/thumbnail-stats.json" download>Actual still gallery byte statistics ↓</a><a href="./native-stills/manifest.json" download>Still provenance manifest ↓</a></div></div>}
  <p>Native videos use genuine captured frames and immutable source provenance. The original H.264 MP4 remains downloadable; qualified WebM VP9 alternatives are chosen when suitable.</p></section>
  <section id="benchmark"><h2>Measured format benchmark</h2><p>December 26, 2026 review: nine real native clips across Flutter, Kotlin and SwiftUI, compared at the same resolution and 8 fps within each clip. Headless Chromium cold cache, 80 ms simulated RTT and 1.5 Mbps downlink. Median of per-clip medians:</p><div className="overflow-x-auto"><table className="w-full text-sm"><thead><tr><th>Format</th><th>Median size (bytes)</th><th>First frame (ms)</th></tr></thead><tbody>{[["H.264 MP4","10,808","151"],["WebM VP9","8,208","136"],["Animated WebP","10,186","138"],["GIF","34,548","275"]].map(row=><tr key={row[0]}>{row.map((cell,index)=><td key={index}>{cell}</td>)}</tr>)}</tbody></table></div>
  <h3>Revised-source lab measurement</h3><p>Recorded December 26, 2026 (UTC), exact green run 52013158261 after native Kotlin source updates. Nine exact source clips, the same 8 fps comparison and controlled Chromium network setup. Median of per-clip medians:</p><div className="overflow-x-auto"><table className="w-full text-sm"><thead><tr><th>Format</th><th>Median size (bytes)</th><th>First frame (ms)</th></tr></thead><tbody>{[["H.264 MP4","11,496","151"],["WebM VP9","9,119","138"],["Animated WebP","10,448","145"],["GIF","39,743","298"]].map(row=><tr key={row[0]}>{row.map((cell,index)=><td key={index}>{cell}</td>)}</tr>)}</tbody></table></div><div className="span-link-row"><a href="./native-videos/format-benchmark-reviewed-revised.json" download>Download exact revised measurement JSON ↓</a><a className="span-source" href="https://github.com/rsmp15/span/actions/runs/52013158261">Revised measurement run ↗</a></div><p>Both sets are historical controlled samples. Rebuilds reuse a previously measured snapshot only if all nine source digests and measurement setup match; otherwise they remeasure. These controlled pilot measurements are not a prediction for every device, network, full-resolution recording or production host. Animated WebP is for lightweight gallery hover, not a replacement for full-quality detail recordings or a claim that WebP always saves bytes. GIF is not used.</p><div className="span-link-row"><a href="./native-videos/format-benchmark-reviewed.json" download>Download exact reviewed benchmark JSON ↓</a><a className="span-source" href="https://github.com/rsmp15/span/actions/runs/52002007341">Verified source run ↗</a></div></section>
  <section id="verification"><h2>Verification</h2><p>Each published native MP4 is source-linked and checksum-validated. Full WebM compatibility alternatives are accepted only at the configured duration, dimensions, bytes and SSIM threshold. Reduced-motion preferences stop automatic playback effects. The browser only exposes seek controls when the actual selected media has a seekable range.</p></section>
 </DocsBody></>;
}
export function DeveloperGuide({guide}:{guide:GuideId}){
if(guide==="performance")return <MediaPerformance/>;
if(guide==="landing")return <><DocsTitle>Span</DocsTitle><DocsBody><LandingIntro/><p><a href="./">Explore the complete catalog →</a></p></DocsBody></>;
if(guide==="flutter"||guide==="swiftui"||guide==="kotlin"){const g=frameworkGuides[guide];return <><DocsTitle>Getting started with {g.title}</DocsTitle><DocsDescription>Install the exact verified source package and start building with the native components.{guide==="flutter"?" This exact Flutter source includes 106 baseline and 15 original Advanced families; the Advanced native verification is Android API36 emulator only, with 11 still-only examples and four genuine gesture videos. Flutter Glass is not included at this revision.":guide==="kotlin"?" This combined Kotlin package contains all 133 catalog families, including the 27 original Glass and Advanced controls and 14 revised core/motion controls. Each native preview identifies its own source and capture revision.":guide==="swiftui"?" The baseline package below is separately verified. The 15 original Advanced SwiftUI examples use their exact source revision 2836604, with iPhone16 Pro iOS26.2 actual still/interaction evidence; no new recording or combined Glass/Advanced aggregate release is claimed.":""}</DocsDescription><DocsBody><section id="requirements"><h2>Requirements</h2><p>{g.requirements}</p></section><section id="installation"><h2>Installation</h2><CopyBlock code={g.install} label="Pinned source installation"/><p>No registry publication is implied. These commands use the open-source repository directly. {guide==="flutter"&&<>The attachment example uses the Flutter team’s BSD‑3‑Clause <a href="./docs/licenses/flutter-file-selector-BSD.txt">file_selector 1.1.0 license</a>; the public package itself requires only the Flutter SDK.</>}{guide==="swiftui"&&<> For a SwiftUI Advanced component, check out its <a href="https://github.com/rsmp15/span/tree/2836604256980b4cde8aea6b16beffbd0b08e052/packages/swift">exact standalone source revision</a> and follow the source setup on its component page.</>}</p></section><section id="implementation"><h2>Implementation</h2><CopyBlock code={g.example} label={g.title+" example"}/><p>Browse the component catalog, choose {g.title}, and copy the exact example for the selected component.</p><a className="span-source" href={"https://github.com/rsmp15/span/tree/"+g.pin+"/"+g.path}>View verified package source ↗</a></section><section id="next"><h2>Next steps</h2><div className="span-link-row"><a href="./#components">All components →</a><a href="?guide=implementation">Implementation guide →</a><a href="?guide=mcp">AI tools & MCP →</a></div></section></DocsBody></>;}
if(guide==="implementation")return <><DocsTitle>Implementation</DocsTitle><DocsDescription>Use Span in a real native project.</DocsDescription><DocsBody><section id="workflow"><h2>Workflow</h2><ol><li>Choose and install your native library from an immutable source revision.</li><li>Use the framework-specific theme and imports from the getting started guides.</li><li>Open a family in the catalog, select your framework, and copy its usage example.</li><li>Use native recordings as visual references; validate your application on devices and with accessibility settings.</li></ol></section><section id="libraries"><h2>Native libraries</h2><div className="span-framework-links">{Object.entries(frameworkGuides).map(([id,g])=><a key={id} href={"?guide="+id}><strong>{g.title}</strong><span>Setup and implementation →</span></a>)}</div></section><section id="verification"><h2>Verification</h2><p>Device captures and source examples are separately verified. A React interactive web preview is not a native runtime, and simulator results are not a guarantee of exact upstream parity.</p></section></DocsBody></>;
if(guide==="mcp")return <><DocsTitle>AI tools & MCP</DocsTitle><DocsDescription>Bring the Span component catalog into your own coding assistant.</DocsDescription><DocsBody><section id="markdown"><h2>Machine-readable docs</h2><div className="span-link-row">{["llms.txt","llms-full.txt","llms-components.txt","llms-patterns.txt","DESIGN.md"].map(name=><a key={name} href={"./"+name} download>{name} ↓</a>)}</div><p>Download these versioned plain-text sources, or copy a useful prompt from a component page. Span does not send project files or AI requests to an external service.</p></section><section id="mcp"><h2>Local MCP server</h2><a className="span-primary-link" href="./mcp/span-mcp.zip" download>Download Span MCP</a><p>Unpack and follow the included README for the read-only local server. It uses the checked component catalog and immutable native source references. No hosted MCP service or registry package is claimed.</p></section></DocsBody></>;
return <><DocsTitle>Licenses and attribution</DocsTitle><DocsDescription>Source provenance, license terms, and third-party notices.</DocsDescription><DocsBody><section id="license"><h2>Span source</h2><p>Span's original code is Apache-2.0. Adapted source retains the upstream terms and copyright notices. Additional Liquid Glass and Advanced native components are original Span implementations, using public platform SDKs and recorded verification scopes. The project is independent, not endorsed by its upstreams.</p><div className="span-link-row"><a href="./LICENSE" download>Apache-2.0 LICENSE ↓</a><a href="./NOTICE" download>NOTICE ↓</a><a href="./THIRD_PARTY_NOTICES.txt" download>Third-party dependency notices ↓</a></div></section><section id="upstream"><h2>Upstream source</h2><ul><li><a href="https://github.com/heroui-inc/heroui-native/tree/13a45304e1996711ab0dc15f700d24d2027a5b6a">HeroUI Native</a> — Apache-2.0, 44 core families.</li><li><a href="https://github.com/heroui-inc/heroui/tree/ce26c59bbf674e0c54ae48342c4068bc4c158d49">HeroUI React documentation</a> — Apache-2.0, adapted actual layout and React examples.</li><li><a href="https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e">beUI Native</a> and <a href="https://github.com/starc007/ui-components/tree/0820a358bf817735809e2574f9477344df14665a">beUI React</a> — MIT, motion source and adaptation notices.</li></ul><a href="./MOTION-LICENSE" download>Motion MIT notices ↓</a><p>Flutter Advanced attachment demo uses the Flutter team’s BSD‑3‑Clause file_selector 1.1.0, an example-only dependency; the public Flutter package uses only the SDK.</p><a href="./docs/licenses/flutter-file-selector-BSD.txt" download>Exact file_selector BSD license ↓</a></section><section id="assets"><h2>Showcase media</h2><p>Native recordings are separately identified by framework, device, exact capture revision, and checksum. The iPhone bezel is an exact user-supplied presentation asset authorized for this website only; no separate Apache/MIT or redistribution license is asserted. No upstream videos are copied.</p></section></DocsBody></>;
}
export function guideToc(guide:GuideId){const sections:Record<GuideId,string[]>={landing:["Welcome"],flutter:["Requirements","Installation","Implementation","Next"],swiftui:["Requirements","Installation","Implementation","Next"],kotlin:["Requirements","Installation","Implementation","Next"],implementation:["Workflow","Libraries","Verification"],performance:["Delivery","Benchmark","Verification"],mcp:["Markdown","MCP"],licenses:["License","Upstream","Assets"]};return sections[guide].map(title=>({title,url:"#"+title.toLowerCase(),depth:2}));}
