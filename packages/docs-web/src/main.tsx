// Page title/index placement adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/content/docs/en/native/components/index.mdx (Apache-2.0). Span text and native usage content are new.
"use client";
import React, {useEffect,useState} from "react";
import {Toast} from "@heroui/react";
import {WebDemo,getDemoSource} from "./demos";
import {ComponentPreviewContainer} from "./components/component-preview-container";
import {NativeVideoPreview,useNativeRecording} from "./components/native-video-preview";
import {NativeStillPreview,nativeStillFor} from "./components/native-still-preview";
import type {NativeFramework,NativeThemeChoice} from "./native-video-manifest";
import {catalog} from "./catalog";
import snippets from "./snippets.json";
import {ComponentsIndex,getComponentsIndexToc} from "./components/components-index";
import {DocsLayout} from "./components/notebook";
import {DocsPage,DocsTitle,DocsDescription,DocsBody} from "./components/notebook/page";
import {DocsActions} from "./components/notebook/docs-actions";
import {DeveloperGuide,LandingIntro,guideIds,guideToc,type GuideId} from "./developer-guide";
import {PageActions} from "./components/page-actions";


type Framework = "flutter" | "swift" | "kotlin";
type Mode = "dark" | "light";
const languages: {id:Framework;name:string;setup:string;status:string;url:string;run:string}[] = [
  {id:"flutter",name:"Flutter",setup:"Add the packages/flutter directory as a Dart path dependency named span. Use spanTheme() in MaterialApp; mount example(context) in a Scaffold.",status:"Verified at 2d5d427a: 106 catalog render/scroll cases and 62 motion interaction cases passed on both Android and iOS (168 tests each); analysis and 105 widget checks passed. The web preview is React, not Flutter.",url:"https://github.com/rsmp15/span/tree/2d5d427a7bc587415ce110f95c92d09b62fc4003/packages/flutter",run:"https://github.com/rsmp15/span/actions/runs/51953692902"},
  {id:"swift",name:"SwiftUI",setup:"For iOS 16+, add the local packages/swift package to your Xcode project, link SpanUI and display ExampleView().",status:"Verified at a0aa81b4: all 106 catalog entries traversed, 4 iOS simulator UI tests and 5 Swift package unit tests passed; 62 motion screenshot attachments exported. The web preview is React, not SwiftUI.",url:"https://github.com/rsmp15/span/tree/a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da/packages/swift",run:"https://github.com/rsmp15/span/actions/runs/51960355599"},
  {id:"kotlin",name:"Kotlin",setup:"Use JDK 17, Android SDK 35 and Gradle 8.9. Include packages/kotlin :span as an implementation dependency. Call Example() from setContent.",status:"Verified at e4fbf9b5: all 106 catalog navigations and 8 Android API 35 emulator tests passed, with build and unit checks. The web preview is React, not Kotlin.",url:"https://github.com/rsmp15/span/tree/e4fbf9b5b5f663fd1abe0bc610c6abfa59d60bdc/packages/kotlin",run:"https://github.com/rsmp15/span/actions/runs/51959705693"},
];
type ExampleSnippet={code:string;source:string;implementation?:string;copyValidation?:{kind:"flutter-analyze"|"android-compose-compile"|"ios-sdk-compile";run:string;job?:string;sourceCommit:string;sourceSha256:string;status:string};verification?:{status:string;setup:string;packageSource:string;run:string}};
const data = snippets as Record<string,Partial<Record<Framework,ExampleSnippet>>>;
const docsRoot="https://github.com/rsmp15/span";
const items = catalog.categories.flatMap(category=>category.items);
const componentIds = new Set(items.map(item=>item.name));
const videoFramework:Record<Framework,NativeFramework> = {flutter:"flutter",swift:"swiftui",kotlin:"kotlin"};
const motionLanguages:Record<Framework,{setup:string;status:string;url:string;run:string}> = {
 flutter:{setup:"Add the pinned Span Flutter package as a Dart path dependency. Import span.dart and mount Example() inside a MaterialApp using spanTheme().",status:"Verified at 2d5d427a: 106 catalog render/scroll cases and 62 motion interaction cases passed on both Android and iOS (168 tests each); analysis and 105 widget checks passed. The web preview is React, not Flutter.",url:"https://github.com/rsmp15/span/tree/2d5d427a7bc587415ce110f95c92d09b62fc4003/packages/flutter",run:"https://github.com/rsmp15/span/actions/runs/51953692902"},
 swift:{setup:"Link the pinned packages/swift SpanUI product in Xcode for iOS 16+. Import SpanUI and display ExampleView().",status:"Verified at a0aa81b4: all 106 catalog entries traversed, 4 iOS simulator UI tests and 5 Swift package unit tests passed; 62 motion screenshot attachments exported. The web preview is React, not SwiftUI.",url:"https://github.com/rsmp15/span/tree/a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da/packages/swift",run:"https://github.com/rsmp15/span/actions/runs/51960355599"},
 kotlin:{setup:"Use the pinned packages/kotlin :span module with JDK 17, Android SDK 35 and Gradle 8.9. Call Example() from setContent.",status:"Verified at e4fbf9b5: all 106 catalog navigations and 8 Android API 35 emulator tests passed, with build and unit checks. The web preview is React, not Kotlin.",url:"https://github.com/rsmp15/span/tree/e4fbf9b5b5f663fd1abe0bc610c6abfa59d60bdc/packages/kotlin",run:"https://github.com/rsmp15/span/actions/runs/51959705693"},
};
function Brand(){return <a className="span-brand" href="./"><svg className="span-brand-mark" viewBox="0 0 32 32" aria-hidden="true" fill="currentColor"><path d="M4 16 14 4h14l-6 7H17l-5 6H4Z"/><path d="M28 16 18 28H4l6-7h5l5-6h8Z"/></svg><span className="span-wordmark">span<span>.</span></span></a>}
function SidebarHeader(){return <><Brand/><div className="docs-pill flex items-center gap-2 h-9 px-3 text-[13px]"><span>Native components</span><span className="ms-auto text-xs">{items.length}</span></div><div className="flex items-center flex-wrap gap-1 text-xs text-(--docs-fg-muted)"><span>Flutter</span><span>·</span><span>SwiftUI</span><span>·</span><span>Kotlin</span></div></>}
function Setup(){return <section className="mt-12" id="setup"><h2 className="scroll-m-28 text-xl font-semibold mb-4">Quick Start</h2><div className="grid gap-3">{languages.map(lang=><article className="rounded-xl bg-(--docs-card) p-4" key={lang.id}><h3 className="font-semibold">{lang.name}</h3><p className="span-setup mt-2">{lang.setup}</p><a className="span-source text-sm mt-2 inline-block" href={"?guide="+videoFramework[lang.id]}>Setup guide ↗</a></article>)}</div></section>}
function Attribution(){return <p className="text-[13px] leading-6 text-(--docs-fg-muted) mt-10" id="attribution">Span is an independent adaptation of HeroUI Native (Apache-2.0) and public beUI Native motion families (MIT). The docs layout uses adapted open-source HeroUI docs code; selected motion web demos reuse MIT beUI React source. Additional Glass and Advanced components are original Span native examples, not proprietary Pro components. <a className="span-source" href="?guide=licenses">NOTICE</a> · <a className="span-source" href="./LICENSE">License</a>.</p>}
function Overview(){return <><LandingIntro/><DocsTitle id="components">All Components</DocsTitle><DocsDescription>Explore all {items.length} Span families: 44 core, 62 motion{items.length>106?", and "+(items.length-106)+" new native families":""}. Browse available Flutter, SwiftUI and Kotlin Compose source examples.</DocsDescription><DocsBody className="mt-2"><PageActions title="All Components" framework="native" markdown="./llms-components.txt"/><ComponentsIndex/><Setup/><Attribution/></DocsBody></>}
function PreviewTabs({label,prefix,panel,options,value,onChange}:{label:string;prefix:string;panel:string;options:{id:string;label:string}[];value:string;onChange:(value:string)=>void}){
  function move(event:React.KeyboardEvent<HTMLButtonElement>,index:number){
    const count=options.length;
    let next=index;
    if(event.key==="ArrowRight")next=(index+1)%count;
    else if(event.key==="ArrowLeft")next=(index+count-1)%count;
    else if(event.key==="Home")next=0;
    else if(event.key==="End")next=count-1;
    else return;
    event.preventDefault();
    const target=options[next].id;
    onChange(target);
    document.getElementById(prefix+target)?.focus();
  }
  return <div role="tablist" aria-label={label} className="native-preview-tabs">
    {options.map((option,index)=><button key={option.id} id={prefix+option.id} type="button" role="tab" aria-controls={panel} aria-selected={value===option.id} tabIndex={value===option.id?0:-1} className="native-preview-tab" onClick={()=>onChange(option.id)} onKeyDown={event=>move(event,index)}>{option.label}</button>)}
  </div>;
}
function Detail({component,mode}: {component:string;mode:Mode}) {
  const [recordTheme,setRecordTheme]=useState<NativeThemeChoice>("available");
  const [language,setLanguage]=useState<Framework>(()=>data[component].flutter?"flutter":data[component].swift?"swift":"kotlin");
  useEffect(()=>{const params=new URLSearchParams(location.search),selected=params.get("framework"),theme=params.get("recordingTheme");if(selected==="flutter"||selected==="kotlin"||selected==="swiftui")setLanguage(selected==="swiftui"?"swift":selected);if(theme==="light"||theme==="dark"||theme==="legacy")setRecordTheme(theme);},[]);
  function selectFramework(value:string){
    const next=value as Framework;
    setLanguage(next);setFeedback("");
    const url=new URL(location.href);url.searchParams.set("framework",videoFramework[next]);
    window.history.replaceState(null,"",url);
  }
  function selectRecordedTheme(value:string){const next=value as NativeThemeChoice;setRecordTheme(next);const url=new URL(location.href);if(next==="available")url.searchParams.delete("recordingTheme");else url.searchParams.set("recordingTheme",next);window.history.replaceState(null,"",url);}
  const [feedback,setFeedback]=useState("");
  const [previewMode,setPreviewMode]=useState<"native"|"web">("native");
  const recording=useNativeRecording(component,videoFramework[language],componentIds,recordTheme);
  const still=nativeStillFor(component,videoFramework[language]);
  const item=items.find(i=>i.name===component)!;
  const snippet=data[component][language];
  const hasWebReference=!item.nativeOnly;
  const isMotion=hasWebReference&&component.startsWith("motion-");
  const meta=snippet?.verification ? {setup:snippet.verification.setup,status:snippet.verification.status,url:snippet.verification.packageSource,run:snippet.verification.run} : isMotion ? motionLanguages[language] : languages.find(l=>l.id===language)!;
  const demoSource=hasWebReference?getDemoSource(component):null;
  async function copy(){if(!snippet)return;try{await navigator.clipboard.writeText(snippet.code);setFeedback("Copied");}catch{setFeedback("Select code to copy");}}
  const webReference=hasWebReference ? <>
    <ComponentPreviewContainer name={component}><WebDemo id={component}/></ComponentPreviewContainer>
    <p className="span-setup mt-3">{isMotion ? (demoSource?"Actual MIT beUI React web source adapted for Span.":"Independent React web visual reference based on public beUI Native behavior (MIT).") : (demoSource?"Actual open-source HeroUI React demo adapted for Span.":"Independent React web visual reference for this native-only component.")} This interactive web example is not native device footage. {demoSource?<a href={demoSource} className="span-source">Web demo source ↗</a>:null}</p>
  </> : still ? <NativeStillPreview still={still}/> : <div className="native-video-notice" role="status">No interactive React reference for this native-only family. Use the verified native source and recordings where available.</div>;
  return <><DocsTitle>{item.title}</DocsTitle><DocsDescription>Native screen recordings and source-backed examples where verified{hasWebReference?", plus a separate interactive React reference":""}.</DocsDescription>
    {snippet&&<PageActions key={language} title={item.title} framework={languages.find(l=>l.id===language)!.name} markdown={"./docs/"+videoFramework[language]+"/"+component+".md"}/>} 
    <DocsBody className="mt-4">
      <section id="preview"><h2 className="scroll-m-28 text-xl font-semibold mb-3">Preview</h2>
        <div className="native-preview-toolbar">
          <PreviewTabs label="Framework" prefix="native-framework-" panel="native-usage-panel" options={languages.map(lang=>({id:lang.id,label:lang.name}))} value={language} onChange={selectFramework}/>
          <PreviewTabs label="Preview type" prefix="preview-" panel="native-preview-panel" options={hasWebReference?[{id:"native",label:"Native video"},{id:"web",label:"Interactive web preview"}]:[{id:"native",label:"Native preview"}]} value={previewMode} onChange={value=>setPreviewMode(value as "native"|"web")}/>
          {previewMode==="native"&&<PreviewTabs label="Recorded environment" prefix="recorded-theme-" panel="native-preview-panel" options={[{id:"available",label:"Available"},{id:"light",label:"Light"},{id:"dark",label:"Dark"},{id:"legacy",label:"Legacy source"}]} value={recordTheme} onChange={selectRecordedTheme}/>}
        </div>
        {previewMode==="native"&&recording.status!=="loading"&&recording.themeStatus&&<p className="span-setup mt-2" data-recorded-theme-status>Actual recorded environments: Light — {recording.themeStatus.light==="fresh"?"fresh recording":recording.themeStatus.light==="legacy"?"legacy capture, fresh recording pending":"pending"} · Dark — {recording.themeStatus.dark==="fresh"?"fresh recording":recording.themeStatus.dark==="legacy"?"legacy capture, fresh recording pending":"pending"}. Website appearance does not transform recorded media.</p>}
        {item.nativeOnly&&<p className="span-setup mt-2">Verified source: {languages.filter(lang=>data[component][lang.id]).map(lang=>lang.name).join(" · ")}</p>}
        <div role="tabpanel" aria-labelledby={"preview-"+previewMode} id="native-preview-panel">
          {!snippet?<div className="native-video-notice" role="status">No verified {languages.find(l=>l.id===language)!.name} source or recording is available for {item.title} yet.</div>:previewMode==="native" ? (recordTheme!=="available"&&recording.status==="unavailable"?<div className="native-video-notice" role="status" data-native-theme-unavailable>{recording.reason} Choose Available to inspect other actual source evidence.</div>:<NativeVideoPreview key={component+"/"+language+"/"+recordTheme+"/"+(recording.status==="available"?recording.entry.sha256:"pending")} recording={recording} title={item.title} fallback={webReference} hasWebReference={hasWebReference}/>) : webReference}
        </div>
        {previewMode==="native"&&recording.status==="available"&&still&&<p className="span-setup mt-3">Separate verified native still: {still.device.name} · {still.width} × {still.height}. <a className="span-source" href={"./native-stills/"+still.file} download>Original screenshot ↓</a></p>}
      </section>
      <section id="usage" className="mt-10"><h2 className="scroll-m-28 text-xl font-semibold mb-3">Usage</h2>
      {snippet?<>{recording.status==="available"&&recording.entry.themeRecapture&&recording.entry.implementationCommit&&!snippet.verification?.packageSource.includes("/"+recording.entry.implementationCommit+"/")&&<p className="span-setup" data-source-revision-distinct>The selected fresh native recording uses a separately verified implementation revision. <a className="span-source" href={recording.entry.themeRecapture.implementationSourceUrl}>Actual recording source ↗</a> · <a className="span-source" href={recording.entry.themeRecapture.exampleSourceUrl}>Actual recording example ↗</a>. The copied Usage example below retains its own reviewed source and SDK evidence; its revision is not relabeled as the fresh capture source.</p>}<div className="span-code overflow-hidden">
          <div className="flex flex-wrap items-center gap-2 px-3 pt-3">
            <span className="text-sm font-medium">{languages.find(lang=>lang.id===language)?.name} source example</span>
            <a href="#preview" className="span-source text-xs">Change framework</a>
            <button className="docs-pill docs-pill-segment h-7 px-3 text-xs ms-auto" aria-label="Copy code" onClick={copy}>{feedback||"Copy code"}</button>
          </div>
          <div role="tabpanel" id="native-usage-panel" aria-labelledby={"native-framework-"+language}><pre><code>{snippet.code}</code></pre></div>
        </div>
        <p className="span-setup mt-4">{meta.setup}</p><p className="span-setup mt-2">{meta.status} Simulator evidence does not establish every variant, physical-device behavior, pixel-perfect fidelity, or exact upstream motion parity.</p>
        <div className="flex flex-wrap gap-4 mt-3 text-sm"><a className="span-source" href={snippet.implementation||snippet.source}>View source ↗</a><a className="span-source" href={meta.url}>Package setup ↗</a><a className="span-source" href={meta.run}>Verification run ↗</a></div>{snippet.copyValidation&&<details className="span-setup mt-3" data-source-copy-validation><summary>Copied source SDK validation</summary><p>{snippet.copyValidation.status}</p><p>Exact copied text SHA‑256: <code className="native-video-checksum">{snippet.copyValidation.sourceSha256}</code></p><p><a className="span-source" href={snippet.copyValidation.job||snippet.copyValidation.run}>Actual SDK validation evidence ↗</a> · source revision <code>{snippet.copyValidation.sourceCommit.slice(0,8)}</code>. This checks copied source only; native execution and recording evidence remain separate.</p></details>}</>: <div role="tabpanel" id="native-usage-panel" aria-labelledby={"native-framework-"+language}><p className="span-setup">No verified source-backed example for this framework. Choose {languages.filter(lang=>data[component][lang.id]).map(lang=>lang.name).join(" or ")}.</p></div>}
      </section>
      <Attribution/>
    </DocsBody></>
}
export default function App(){
  const [component,setComponent]=useState<string|null>(null);
  const [preview,setPreview]=useState<string|null>(null);
  const [guide,setGuide]=useState<GuideId|null>(null);
  const [mode,setMode]=useState<Mode>("dark");
  const [ready,setReady]=useState(false);
  useEffect(()=>{
    const params=new URLSearchParams(location.search);
    const requested=params.get("component"), capture=params.get("preview");
    setComponent(requested && data[requested]?requested:null);
    const requestedGuide=params.get("guide");setGuide(requestedGuide&&guideIds.has(requestedGuide)?requestedGuide as GuideId:null);
    setPreview(capture && items.some(item=>item.name===capture&&!item.nativeOnly)?capture:null);
    setMode(params.get("theme")==="light" || (!params.has("theme") && localStorage.getItem("span-mode")==="light")?"light":"dark");
    setReady(true);
    if(params.get("search")==="1") requestAnimationFrame(()=>document.querySelector<HTMLInputElement>('input[aria-label="Search components"]')?.focus());
  },[]);
  useEffect(()=>{document.documentElement.classList.toggle("dark",mode==="dark");document.documentElement.dataset.theme=mode;if(ready&&!preview)localStorage.setItem("span-mode",mode);},[mode,ready,preview]);
  if(ready && preview) return <div className="span-demo-capture" data-preview-ready="true"><WebDemo id={preview}/><Toast.Provider/></div>;
  const toc=component?["Preview","Usage","Attribution"].map(title=>({title,url:"#"+title.toLowerCase(),depth:2})):guide?guideToc(guide):[{title:"Welcome",url:"#welcome",depth:2},{title:"All Components",url:"#components",depth:2},...getComponentsIndexToc(catalog),{title:"Quick Start",url:"#setup",depth:2}];
  return <><DocsLayout guide={guide} component={component} actions={<DocsActions mode={mode} setMode={setMode}/>} sidebarHeader={<SidebarHeader/>} mobileTitle={<Brand/>}>
    <DocsPage toc={toc} component={component?items.find(i=>i.name===component)?.title:undefined}>{component?<Detail component={component} mode={mode}/>:guide?<DeveloperGuide guide={guide}/>:<Overview/>}</DocsPage>
  </DocsLayout><Toast.Provider/></>;
}
