// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/components-index/components-index-view.tsx
// Apache-2.0. Span changes: Keep component search, deferred filtering, categories, TOC visibility logic and responsive grid JSX/classes. Replace Free/Pro filtering with functional Span categories, translation with local labels. Retain the original HeroUI SearchField and Tabs JSX.
"use client";

import type {CatalogCategory, CatalogItem, ComponentsCatalog} from "../../catalog";



import {useDeferredValue, useEffect, useMemo, useState} from "react";
import type {Key} from "@heroui/react";
import {SearchField, Tabs} from "@heroui/react";


import {cn} from "../../utils/cn";

import {ComponentTile} from "./component-tile";
import {nativeStillFor} from "../native-still-preview";
import {parseNativeManifest,nativeFrameworkLabels,type NativeFramework,type NativeVideoEntry} from "../../native-video-manifest";

type License = "all" | "interactive" | "display";

const LICENSES: License[] = ["all", "interactive", "display"];
const FILTER_LABELS = {all:"All", interactive:"Interactive", display:"Display & Layout"};
const INTERACTIVE = new Set(["buttons","forms","navigation","overlays","collections","controls","motion-actions","motion-fields","motion-layouts","motion-agents-and-feedback","glass","advanced"]);

function matchesQuery(item: CatalogItem, query: string) {
  if (!query) return true;

  return `${item.title} ${item.name.replaceAll("-", " ")}`.toLowerCase().includes(query);
}

function matchesLicense(category: CatalogCategory, license: License) {
  return license === "all" || (license === "interactive") === INTERACTIVE.has(category.id);
}

function CategorySection({category, isFirst, recordings, framework, framed, playing}: {playing:boolean; category: CatalogCategory; isFirst: boolean; recordings:Map<string,NativeVideoEntry>;framework:NativeFramework;framed:boolean}) {
  return (
    <section className={cn("flex flex-col gap-4", isFirst ? "pt-9" : "pt-12")}>
      <h2
        className="scroll-m-28 text-xl leading-7 font-semibold tracking-[-0.015em] text-(--docs-fg)"
        id={category.id}
      >
        {category.title}
      </h2>
      <div className="grid grid-cols-1 gap-x-4 gap-y-8 sm:grid-cols-2 lg:grid-cols-3">
        {category.items.map((item) => (
          <ComponentTile key={item.name} item={item} entry={recordings.get(item.name)} framework={recordings.get(item.name)?.framework??framework} playing={playing} framed={framed} still={nativeStillFor(item.name,recordings.get(item.name)?.framework??framework)} />
        ))}
      </div>
    </section>
  );
}

export function ComponentsIndexView({catalog}: {catalog: ComponentsCatalog}) {
  const [framework,setFramework]=useState<NativeFramework>("flutter");
  const [framed,setFramed]=useState(true);
  const [nativeEntries,setNativeEntries]=useState<NativeVideoEntry[]>([]);
  const [playing,setPlaying]=useState(false);
  const [hidden,setHidden]=useState(false);
  useEffect(()=>{
    const preference=matchMedia("(prefers-reduced-motion: reduce)");
    const motion=()=>setPlaying(!preference.matches);
    const visibility=()=>setHidden(document.hidden);
    motion();visibility();
    preference.addEventListener("change",motion);
    document.addEventListener("visibilitychange",visibility);
    return ()=>{
      preference.removeEventListener("change",motion);
      document.removeEventListener("visibilitychange",visibility);
    };
  },[]);
  const ids=useMemo(()=>new Set(catalog.categories.flatMap(category=>category.items.map(item=>item.name))),[catalog]);
  useEffect(()=>{
    const controller=new AbortController();
    setNativeEntries([]);
    const load=async (platform:NativeFramework)=>{
      const response=await fetch("./native-videos/frameworks/"+platform+".json",{cache:"no-cache",signal:controller.signal});
      if(!response.ok)throw Error("Unavailable");
      return parseNativeManifest(await response.json(),ids).videos.filter(v=>v.framework===platform);
    };
    // Only Compose covers every family. Always label and open the SDK actually shown.
    const platforms:NativeFramework[]=framed&&framework!=="kotlin"?["kotlin",framework]:[framework];
    Promise.all(platforms.map(key=>load(key).catch(()=>[]))).then(groups=>{
      if(!controller.signal.aborted)setNativeEntries(groups.flat());
    });
    return ()=>controller.abort();
  },[ids,framework,framed]);
  const recordings=useMemo(()=>new Map(nativeEntries.map(item=>[item.componentId,item])),[nativeEntries]);
  const [license, setLicense] = useState<License>("all");
  const [query, setQuery] = useState("");
  const deferredQuery = useDeferredValue(query.trim().toLowerCase());

  const visibleCategories = useMemo(
    () =>
      catalog.categories
        .map((category) => ({
          ...category,
          items: category.items.filter(
            (item) => matchesLicense(category, license) && matchesQuery(item, deferredQuery),
          ),
        }))
        .filter((category) => category.items.length > 0),
    [catalog, deferredQuery, license],
  );

  // Hide TOC entries whose section is filtered out.
  const hiddenTocCss = useMemo(() => {
    const visibleIds = new Set(visibleCategories.map((category) => category.id));

    return catalog.categories
      .filter((category) => !visibleIds.has(category.id))
      .map(
        (category) =>
          `:is(#nd-toc,[data-toc-popover-content]) a[href="#${category.id}"]{display:none}`,
      )
      .join("");
  }, [catalog, visibleCategories]);

  return (
    <div className="not-prose flex flex-col">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <Tabs selectedKey={license} onSelectionChange={(key: Key) => setLicense(String(key) as License)}>
          <Tabs.ListContainer>
            <Tabs.List aria-label="Filter components">
              {LICENSES.map((id) => (
                <Tabs.Tab key={id} className="h-7 px-3 text-[13px] whitespace-nowrap" id={id}>
                  {FILTER_LABELS[id]}
                  <Tabs.Indicator />
                </Tabs.Tab>
              ))}
            </Tabs.List>
          </Tabs.ListContainer>
        </Tabs>
        <SearchField
          aria-label="Search components"
          className="w-full sm:ms-auto sm:w-60"
          value={query}
          variant="secondary"
          onChange={setQuery}
        >
          <SearchField.Group className="h-8.5 rounded-full">
            <SearchField.SearchIcon />
            <SearchField.Input aria-label="Search components" className="text-[13px]" placeholder="Filter components" />
            <SearchField.ClearButton />
          </SearchField.Group>
        </SearchField>
      </div>

      <div className="gallery-settings">
        <label>Preferred platform
          <select id="native-thumbnail-framework" className="docs-pill h-8 px-3" value={framework} onChange={event=>setFramework(event.target.value as NativeFramework)}>
            {Object.entries(nativeFrameworkLabels).map(([id,label])=><option key={id} value={id}>{label}</option>)}
          </select>
        </label>
        <label>Presentation
          <select id="native-thumbnail-frame" aria-label="Device presentation frame" className="docs-pill h-8 px-3" value={framed?"provided":"unframed"} onChange={event=>setFramed(event.target.value==="provided")}>
            <option value="provided">Phone demo</option><option value="unframed">Screen only</option>
          </select>
        </label>
        <button type="button" className="docs-pill h-8 px-3" onClick={()=>setPlaying(value=>!value)}>
          {playing?"Pause previews":"Play previews"}
        </button>
      </div>
      {visibleCategories.map((category, index) => (
        <CategorySection key={category.id} category={category} isFirst={index === 0} recordings={recordings} framework={framework} framed={framed} playing={playing&&!hidden} />
      ))}

      {visibleCategories.length === 0 ? (
        <p className="pt-12 text-sm text-(--docs-fg-muted)">
          No components match “{query.trim()}”.
        </p>
      ) : null}

      {hiddenTocCss ? <style>{hiddenTocCss}</style> : null}
    </div>
  );
}
