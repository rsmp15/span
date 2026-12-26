// Page title/index placement adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/content/docs/en/native/components/index.mdx (Apache-2.0). Span text and native usage content are new.
"use client";
import React, {useEffect,useState} from "react";
import {Toast} from "@heroui/react";
import {WebDemo,getDemoSource} from "./demos";
import {ComponentPreviewContainer} from "./components/component-preview-container";
import {catalog} from "./catalog";
import snippets from "./snippets.json";
import {ComponentsIndex,getComponentsIndexToc} from "./components/components-index";
import {DocsLayout} from "./components/notebook";
import {DocsPage,DocsTitle,DocsDescription,DocsBody} from "./components/notebook/page";
import {DocsActions} from "./components/notebook/docs-actions";


type Framework = "flutter" | "swift" | "kotlin";
type Mode = "dark" | "light";
const languages: {id:Framework;name:string;setup:string;status:string;url:string}[] = [
  {id:"flutter",name:"Flutter",setup:"Add the packages/flutter directory as a Dart path dependency named span. Use spanTheme() in MaterialApp; mount example(context) in a Scaffold.",status:"44 Android and 44 iOS simulator render/scroll checks passed at f7edaba. The visual demo is React on the web.",url:"https://github.com/rsmp15/span/tree/f7edabab94961ad7fe408d2ac2e31783f7727357/packages/flutter"},
  {id:"swift",name:"SwiftUI",setup:"For iOS 16+, add the local packages/swift package to your Xcode project, link SpanUI and display ExampleView().",status:"Native package and component examples available; simulator navigation verification pending at latest f7d5892f revision. The visual demo is React, not native SwiftUI.",url:"https://github.com/rsmp15/span/tree/codex/swiftui-span/packages/swift"},
  {id:"kotlin",name:"Kotlin",setup:"Use JDK 17, Android SDK 35 and Gradle 8.9. Include packages/kotlin :span as an implementation dependency. Call Example() from setContent.",status:"Android API 35 emulator CI passed at 05d123aa, including 44 catalog navigation and three interaction tests. The visual demo is React, not native Kotlin.",url:"https://github.com/rsmp15/span/tree/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin"},
];
const data = snippets as Record<string, Record<Framework,{code:string;source:string;implementation?:string}>>;
const docsRoot="https://github.com/rsmp15/span";
const items = catalog.categories.flatMap(category=>category.items);
function Brand(){return <a className="span-brand" href="./"><svg className="span-brand-mark" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7"><path d="M3 7 12 2l9 5-9 5-9-5Z"/><path d="m3 12 9 5 9-5M3 17l9 5 9-5"/></svg>Span</a>}
function SidebarHeader(){return <><Brand/><div className="docs-pill flex items-center gap-2 h-9 px-3 text-[13px]"><span>Native components</span><span className="ms-auto text-xs">44</span></div><div className="flex items-center flex-wrap gap-1 text-xs text-(--docs-fg-muted)"><span>Flutter</span><span>·</span><span>SwiftUI</span><span>·</span><span>Kotlin</span></div></>}
function Setup(){return <section className="mt-12" id="setup"><h2 className="scroll-m-28 text-xl font-semibold mb-4">Quick Start</h2><div className="grid gap-3">{languages.map(lang=><article className="rounded-xl bg-(--docs-card) p-4" key={lang.id}><h3 className="font-semibold">{lang.name}</h3><p className="span-setup mt-2">{lang.setup}</p><a className="span-source text-sm mt-2 inline-block" href={lang.url}>Package source ↗</a></article>)}</div></section>}
function Attribution(){return <p className="text-[13px] leading-6 text-(--docs-fg-muted) mt-10" id="attribution">Span is an independent adaptation of HeroUI Native, Apache-2.0. The documentation layout contains adapted open-source HeroUI docs code. <a className="span-source" href={docsRoot+"/blob/codex/span-heroui-source-docs/NOTICE"}>NOTICE</a> · <a className="span-source" href={docsRoot+"/blob/main/LICENSE"}>License</a>.</p>}
function Overview(){return <><DocsTitle>All Components</DocsTitle><DocsDescription>Every Span component in one place. Explore native Flutter, SwiftUI and Kotlin Compose usage examples.</DocsDescription><DocsBody className="mt-2"><ComponentsIndex/><Setup/><Attribution/></DocsBody></>}
function Detail({component,mode}: {component:string;mode:Mode}) {
  const [language,setLanguage]=useState<Framework>("flutter");
  const [feedback,setFeedback]=useState("");
  const item=items.find(i=>i.name===component)!;
  const snippet=data[component][language];
  const meta=languages.find(l=>l.id===language)!;
  const demoSource=getDemoSource(component);
  async function copy(){try{await navigator.clipboard.writeText(snippet.code);setFeedback("Copied");}catch{setFeedback("Select code to copy");}}
  return <><DocsTitle>{item.title}</DocsTitle><DocsDescription>Live React web reference and source-backed examples for each supported native framework.</DocsDescription>
    <DocsBody className="mt-4">
      <section id="preview"><h2 className="scroll-m-28 text-xl font-semibold mb-3">Preview</h2>
        <ComponentPreviewContainer name={component}><WebDemo id={component}/></ComponentPreviewContainer>
        <p className="span-setup mt-3">{demoSource?"Actual open-source HeroUI React demo adapted for Span.":"Independent React web visual reference for this native-only component."} This is not a Flutter, SwiftUI or Kotlin native preview. {demoSource?<a href={demoSource} className="span-source">Web demo source ↗</a>:null}</p>
      </section>
      <section id="usage" className="mt-10"><h2 className="scroll-m-28 text-xl font-semibold mb-3">Usage</h2>
        <div className="span-code overflow-hidden">
          <div role="tablist" aria-label="Framework" className="flex flex-wrap items-center gap-1 px-2 pt-2">
            {languages.map(lang=><button key={lang.id} role="tab" aria-selected={language===lang.id} className="docs-pill-segment h-7 rounded-full px-3 text-sm" style={language===lang.id?{background:"var(--default)",color:"var(--foreground)"}:{}} onClick={()=>{setLanguage(lang.id);setFeedback("");}}>{lang.name}</button>)}
            <button className="docs-pill docs-pill-segment h-7 px-3 text-xs ms-auto" aria-label="Copy code" onClick={copy}>{feedback||"Copy code"}</button>
          </div>
          <div role="tabpanel"><pre><code>{snippet.code}</code></pre></div>
        </div>
        <p className="span-setup mt-4">{meta.setup}</p><p className="span-setup mt-2">{meta.status}</p>
        <div className="flex flex-wrap gap-4 mt-3 text-sm"><a className="span-source" href={snippet.implementation||snippet.source}>View source ↗</a><a className="span-source" href={meta.url}>Package setup ↗</a></div>
      </section>
      <Attribution/>
    </DocsBody></>
}
export default function App(){
  const [component,setComponent]=useState<string|null>(null);
  const [preview,setPreview]=useState<string|null>(null);
  const [mode,setMode]=useState<Mode>("dark");
  const [ready,setReady]=useState(false);
  useEffect(()=>{
    const params=new URLSearchParams(location.search);
    const requested=params.get("component"), capture=params.get("preview");
    setComponent(requested && data[requested]?requested:null);
    setPreview(capture && data[capture]?capture:null);
    setMode(params.get("theme")==="light" || (!params.has("theme") && localStorage.getItem("span-mode")==="light")?"light":"dark");
    setReady(true);
    if(params.get("search")==="1") requestAnimationFrame(()=>document.querySelector<HTMLInputElement>('input[aria-label="Search components"]')?.focus());
  },[]);
  useEffect(()=>{document.documentElement.classList.toggle("dark",mode==="dark");document.documentElement.dataset.theme=mode;if(ready&&!preview)localStorage.setItem("span-mode",mode);},[mode,ready,preview]);
  if(ready && preview) return <div className="span-demo-capture" data-preview-ready="true"><WebDemo id={preview}/><Toast.Provider/></div>;
  const toc=component?["Preview","Usage","Attribution"].map(title=>({title,url:"#"+title.toLowerCase(),depth:2})):[...getComponentsIndexToc(catalog),{title:"Quick Start",url:"#setup",depth:2}];
  return <><DocsLayout component={component} actions={<DocsActions mode={mode} setMode={setMode}/>} sidebarHeader={<SidebarHeader/>} mobileTitle={<Brand/>}>
    <DocsPage toc={toc} component={component?items.find(i=>i.name===component)?.title:undefined}>{component?<Detail component={component} mode={mode}/>:<Overview/>}</DocsPage>
  </DocsLayout><Toast.Provider/></>;
}
