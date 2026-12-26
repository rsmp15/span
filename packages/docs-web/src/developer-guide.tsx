"use client";
// Span developer pages. Installation commands pin the verified source revisions, not published registries.
import {useState} from "react";
import {catalogCount} from "./catalog";
import {DocsTitle,DocsDescription,DocsBody} from "./components/notebook/page";

export type GuideId="landing"|"flutter"|"swiftui"|"kotlin"|"implementation"|"mcp"|"licenses";
export const guideIds=new Set<string>(["landing","flutter","swiftui","kotlin","implementation","mcp","licenses"]);
export const frameworkGuides={
flutter:{title:"Flutter",pin:"2d5d427a7bc587415ce110f95c92d09b62fc4003",path:"packages/flutter",requirements:"Flutter stable with Dart SDK ^3.13.0. For Android or iOS, configure the matching Flutter toolchain.",install:`# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  span:
    git:
      url: https://github.com/rsmp15/span.git
      ref: 2d5d427a7bc587415ce110f95c92d09b62fc4003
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
kotlin:{title:"Kotlin Compose",pin:"3831c7a17e81f2f476fb33d327717c20df8322b6",path:"packages/kotlin",requirements:"JDK 17, Android SDK 35, Gradle 8.9, AGP 8.7.3, Kotlin and Compose plugin 2.0.21. Minimum API 24.",install:`git clone https://github.com/rsmp15/span.git
cd span
git checkout 3831c7a17e81f2f476fb33d327717c20df8322b6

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
export function DeveloperGuide({guide}:{guide:GuideId}){
if(guide==="landing")return <><DocsTitle>Span</DocsTitle><DocsBody><LandingIntro/><p><a href="./">Explore the complete catalog →</a></p></DocsBody></>;
if(guide==="flutter"||guide==="swiftui"||guide==="kotlin"){const g=frameworkGuides[guide];return <><DocsTitle>Getting started with {g.title}</DocsTitle><DocsDescription>Install the exact verified source package and start building with the native components.{guide==="kotlin"?" This combined Kotlin package contains all 133 catalog families, including the 27 original Glass and Advanced controls.":""}</DocsDescription><DocsBody><section id="requirements"><h2>Requirements</h2><p>{g.requirements}</p></section><section id="installation"><h2>Installation</h2><CopyBlock code={g.install} label="Pinned source installation"/><p>No registry publication is implied. These commands use the open-source repository directly.</p></section><section id="implementation"><h2>Implementation</h2><CopyBlock code={g.example} label={g.title+" example"}/><p>Browse the component catalog, choose {g.title}, and copy the exact example for the selected component.</p><a className="span-source" href={"https://github.com/rsmp15/span/tree/"+g.pin+"/"+g.path}>View verified package source ↗</a></section><section id="next"><h2>Next steps</h2><div className="span-link-row"><a href="./#components">All components →</a><a href="?guide=implementation">Implementation guide →</a><a href="?guide=mcp">AI tools & MCP →</a></div></section></DocsBody></>;}
if(guide==="implementation")return <><DocsTitle>Implementation</DocsTitle><DocsDescription>Use Span in a real native project.</DocsDescription><DocsBody><section id="workflow"><h2>Workflow</h2><ol><li>Choose and install your native library from an immutable source revision.</li><li>Use the framework-specific theme and imports from the getting started guides.</li><li>Open a family in the catalog, select your framework, and copy its usage example.</li><li>Use native recordings as visual references; validate your application on devices and with accessibility settings.</li></ol></section><section id="libraries"><h2>Native libraries</h2><div className="span-framework-links">{Object.entries(frameworkGuides).map(([id,g])=><a key={id} href={"?guide="+id}><strong>{g.title}</strong><span>Setup and implementation →</span></a>)}</div></section><section id="verification"><h2>Verification</h2><p>Device captures and source examples are separately verified. A React interactive web preview is not a native runtime, and simulator results are not a guarantee of exact upstream parity.</p></section></DocsBody></>;
if(guide==="mcp")return <><DocsTitle>AI tools & MCP</DocsTitle><DocsDescription>Bring the Span component catalog into your own coding assistant.</DocsDescription><DocsBody><section id="markdown"><h2>Machine-readable docs</h2><div className="span-link-row">{["llms.txt","llms-full.txt","llms-components.txt","llms-patterns.txt","DESIGN.md"].map(name=><a key={name} href={"./"+name} download>{name} ↓</a>)}</div><p>Download these versioned plain-text sources, or copy a useful prompt from a component page. Span does not send project files or AI requests to an external service.</p></section><section id="mcp"><h2>Local MCP server</h2><a className="span-primary-link" href="./mcp/span-mcp.zip" download>Download Span MCP</a><p>Unpack and follow the included README for the read-only local server. It uses the checked component catalog and immutable native source references. No hosted MCP service or registry package is claimed.</p></section></DocsBody></>;
return <><DocsTitle>Licenses and attribution</DocsTitle><DocsDescription>Source provenance, license terms, and third-party notices.</DocsDescription><DocsBody><section id="license"><h2>Span source</h2><p>Span's original code is Apache-2.0. Adapted source retains the upstream terms and copyright notices. Additional Liquid Glass and Advanced native components are original Span implementations, using public platform SDKs and recorded verification scopes. The project is independent, not endorsed by its upstreams.</p><div className="span-link-row"><a href="./LICENSE" download>Apache-2.0 LICENSE ↓</a><a href="./NOTICE" download>NOTICE ↓</a><a href="./THIRD_PARTY_NOTICES.txt" download>Third-party dependency notices ↓</a></div></section><section id="upstream"><h2>Upstream source</h2><ul><li><a href="https://github.com/heroui-inc/heroui-native/tree/13a45304e1996711ab0dc15f700d24d2027a5b6a">HeroUI Native</a> — Apache-2.0, 44 core families.</li><li><a href="https://github.com/heroui-inc/heroui/tree/ce26c59bbf674e0c54ae48342c4068bc4c158d49">HeroUI React documentation</a> — Apache-2.0, adapted actual layout and React examples.</li><li><a href="https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e">beUI Native</a> and <a href="https://github.com/starc007/ui-components/tree/0820a358bf817735809e2574f9477344df14665a">beUI React</a> — MIT, motion source and adaptation notices.</li></ul><a href="./MOTION-LICENSE" download>Motion MIT notices ↓</a></section><section id="assets"><h2>Showcase media</h2><p>Native recordings are separately identified by framework, device, exact capture revision, and checksum. The iPhone bezel is an exact user-supplied presentation asset authorized for this website only; no separate Apache/MIT or redistribution license is asserted. No upstream videos are copied.</p></section></DocsBody></>;
}
export function guideToc(guide:GuideId){const sections:Record<GuideId,string[]>={landing:["Welcome"],flutter:["Requirements","Installation","Implementation","Next"],swiftui:["Requirements","Installation","Implementation","Next"],kotlin:["Requirements","Installation","Implementation","Next"],implementation:["Workflow","Libraries","Verification"],mcp:["Markdown","MCP"],licenses:["License","Upstream","Assets"]};return sections[guide].map(title=>({title,url:"#"+title.toLowerCase(),depth:2}));}
