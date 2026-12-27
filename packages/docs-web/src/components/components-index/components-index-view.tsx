// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/components-index/components-index-view.tsx
// Apache-2.0. Span changes: Keep component search, deferred filtering, categories, TOC visibility logic and responsive grid JSX/classes. Replace Free/Pro filtering with functional Span categories, translation with local labels. Retain the original HeroUI SearchField and Tabs JSX.
"use client";

import type {CatalogCategory, CatalogItem, ComponentsCatalog} from "../../catalog";



import {useDeferredValue, useEffect, useMemo, useState} from "react";
import type {Key} from "@heroui/react";
import {SearchField, Tabs} from "@heroui/react";


import {cn} from "../../utils/cn";

import {ComponentTile} from "./component-tile";
import {nativeStillFor,nativeStills} from "../native-still-preview";
import {parseNativeManifest,nativeFrameworkLabels,selectNativeVideo,type NativeManifest,type NativeThemeChoice,type NativeFramework,type NativeVideoEntry} from "../../native-video-manifest";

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

function CategorySection({category, isFirst, recordings, framework, framed, requestedTheme}: {category: CatalogCategory; isFirst: boolean; recordings:Map<string,NativeVideoEntry>;framework:NativeFramework;framed:boolean;requestedTheme:NativeThemeChoice}) {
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
          <ComponentTile key={item.name} item={item} entry={recordings.get(item.name)} framework={framework} framed={framed} requestedTheme={requestedTheme} still={nativeStillFor(item.name,framework)} />
        ))}
      </div>
    </section>
  );
}

export function ComponentsIndexView({catalog}: {catalog: ComponentsCatalog}) {
  const [framework,setFramework]=useState<NativeFramework>("flutter");
  const [framed,setFramed]=useState(true);
  const [requestedTheme,setRequestedTheme]=useState<NativeThemeChoice>("available");
  const [nativeManifest,setNativeManifest]=useState<NativeManifest>({schemaVersion:1,videos:[],themeVideos:[]});
  const ids=useMemo(()=>new Set(catalog.categories.flatMap(category=>category.items.map(item=>item.name))),[catalog]);
  useEffect(()=>{
    const controller=new AbortController();
    setNativeManifest({schemaVersion:1,videos:[],themeVideos:[]});
    fetch("./native-videos/frameworks/"+framework+".json",{cache:"no-cache",signal:controller.signal}).then(r=>{if(!r.ok)throw Error("Unavailable");return r.json();}).then(value=>setNativeManifest(parseNativeManifest(value,ids))).catch(()=>{});
    return ()=>controller.abort();
  },[ids,framework]);
  const recordings=useMemo(()=>{const entries=new Map<string,NativeVideoEntry>();for(const id of ids){const v=selectNativeVideo(nativeManifest,id,framework,requestedTheme);if(v)entries.set(id,v);}return entries;},[nativeManifest,framework,requestedTheme,ids]);
  const fresh=nativeManifest.themeVideos??[],freshBoth=[...ids].filter(id=>fresh.some(x=>x.componentId===id&&x.framework===framework&&x.theme==="light")&&fresh.some(x=>x.componentId===id&&x.framework===framework&&x.theme==="dark")).length;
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

      <div className="flex flex-wrap items-center gap-2 mt-4 text-sm"><label htmlFor="native-thumbnail-framework">Native thumbnails</label><select id="native-thumbnail-framework" className="docs-pill h-8 px-3" value={framework} onChange={event=>setFramework(event.target.value as NativeFramework)}>{Object.entries(nativeFrameworkLabels).map(([id,label])=><option key={id} value={id}>{label}</option>)}</select><label htmlFor="native-thumbnail-theme">Recorded theme</label><select id="native-thumbnail-theme" className="docs-pill h-8 px-3" value={requestedTheme} onChange={event=>setRequestedTheme(event.target.value as NativeThemeChoice)}><option value="available">Available</option><option value="light">Light</option><option value="dark">Dark</option><option value="legacy">Legacy source</option></select><label htmlFor="native-thumbnail-frame">Presentation</label><select id="native-thumbnail-frame" aria-label="Device presentation frame" className="docs-pill h-8 px-3" value={framed?"provided":"unframed"} onChange={event=>setFramed(event.target.value==="provided")}><option value="provided">Provided phone bezel</option><option value="unframed">Unframed source</option></select><span className="span-setup">Owner-supplied frame presents native captures without changing their source runtime. {fresh.length} fresh theme recording{fresh.length===1?"":"s"} · {freshBoth} with both fresh themes. Legacy recordings remain separately labeled. {[...recordings.values()].filter(entry=>entry.thumbnail).length} native video thumbnails · {nativeStills.filter(s=>s.framework===framework).length} genuine still screenshots · hover or focus to animate recordings. Unavailable thumbnails show React reference images where verified, or source availability for native-only families.</span></div>
      {visibleCategories.map((category, index) => (
        <CategorySection key={category.id} category={category} isFirst={index === 0} recordings={recordings} framework={framework} framed={framed} requestedTheme={requestedTheme} />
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
