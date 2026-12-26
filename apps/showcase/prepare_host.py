"""Assemble the exact upstream example, applying only audited Span overlays."""
import argparse, json, re, shutil, hashlib, base64, io, pathlib, subprocess
from PIL import Image, ImageDraw, ImageFont
p=argparse.ArgumentParser()
p.add_argument("--host",required=True,type=pathlib.Path)
p.add_argument("--span",required=True,type=pathlib.Path)
p.add_argument("--flutter-registry",required=True,type=pathlib.Path)
a=p.parse_args();host=a.host.resolve();span=a.span.resolve()
overlay=span/"apps/showcase";example=host/"example";src=example/"src"
def rep(path,old,new):
    s=path.read_text()
    if s.count(old)!=1:raise ValueError(f"Expected one anchor in {path}: {old[:80]}")
    path.write_text(s.replace(old,new,1))
def font(size,bold=False):
    try:return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if bold else "")+".ttf",size)
    except OSError:return ImageFont.load_default()
def art(name,w,h):
    """Original local artwork: no copied pixels from any upstream asset."""
    digest=hashlib.sha256(name.encode()).digest();dark="dark" in name
    bg=(20,20,22) if dark else (240,241,244);fg=(245,245,245) if dark else (20,20,22);panel=(38,38,40) if dark else (255,255,255)
    accent=(35+digest[0]//3,80+digest[1]//2,100+digest[2]//3)
    im=Image.new("RGB",(w,h),bg);d=ImageDraw.Draw(im)
    if "logo" in name:
        d.text((w/2,h/2),"span.",anchor="mm",font=font(max(10,int(min(w*.19,h*.85))),True),fill=fg)
    elif "icon" in name:
        r=int(min(w,h)*.34);d.rounded_rectangle((w/2-r,h/2-r,w/2+r,h/2+r),radius=int(r*.22),fill=(4,133,247))
        d.text((w/2,h/2),"S",anchor="mm",font=font(max(10,int(r*1.2)),True),fill="white")
    elif "avatar" in name:
        d.rectangle((0,0,w,h),fill=accent);r=min(w,h)*.18
        d.ellipse((w/2-r,h*.36-r,w/2+r,h*.36+r),fill=(245,229,218));d.rounded_rectangle((w*.23,h*.59,w*.77,h*1.08),radius=int(r*.6),fill=(247,247,250))
    elif "themes" in name:
        for i,color in enumerate([(4,133,247),(137,89,213),(33,157,124),(3,174,224)]):
            x=w*(.09+i*.215);d.rounded_rectangle((x,h*.2,x+w*.17,h*.8),radius=max(2,int(w*.035)),fill=color)
            d.ellipse((x+w*.04,h*.34,x+w*.12,h*.34+w*.08),fill=(245,245,248))
    elif "home-" in name:
        for i in range(3):
            x=w*(.07+i*.31);y=h*(.18+(i%2)*.13)
            d.rounded_rectangle((x,y,x+w*.27,y+h*.56),radius=max(2,int(w*.026)),fill=panel)
            d.rounded_rectangle((x+w*.04,y+h*.11,x+w*.21,y+h*.19),radius=max(2,int(w*.015)),fill=(4,133,247))
            d.rectangle((x+w*.04,y+h*.25,x+w*.16,y+h*.28),fill=(142,149,159));d.rounded_rectangle((x+w*.04,y+h*.37,x+w*.17,y+h*.43),radius=10,fill=(72,184,146))
    elif "pancake" in name:
        d.ellipse((w*.1,h*.2,w*.9,h*.9),fill="white")
        for i in range(4):y=h*(.64-i*.075);d.ellipse((w*.25,y,w*.75,y+h*.18),fill=(198+i*12,137+i*15,66+i*7))
        d.ellipse((w*.43,h*.35,w*.57,h*.44),fill=(255,218,111))
    else:
        d.rounded_rectangle((w*.1,h*.1,w*.9,h*.9),radius=int(min(w,h)*.16),fill=accent)
        for i in range(3):
            x=w*(.22+i*.18);y=h*(.59-i*.13)
            d.ellipse((x,y,x+w*.23,y+w*.23),fill=(239-i*25,244-i*25,245-i*12))
    return im
assets=[]
for path in (example/"assets").rglob("*"):
    if path.suffix.lower() not in {".png",".jpg",".jpeg",".webp"}:continue
    with Image.open(path) as original:w,h=original.size
    art(path.name,w,h).save(path,quality=90,optimize=True);assets.append(str(path.relative_to(host)))
config=example/"app.json";app=json.loads(config.read_text());expo=app["expo"]
expo.update(name="Span",slug="span-showcase",scheme="spanshowcase",version="0.1.0")
expo["android"]["package"]="dev.span.showcase";expo["android"]["versionCode"]=1
expo["ios"]["bundleIdentifier"]="dev.span.showcase"
expo.pop("owner",None);expo.pop("runtimeVersion",None);expo.setdefault("extra",{}).pop("eas",None)
expo["updates"]={"enabled":False,"checkAutomatically":"NEVER"};config.write_text(json.dumps(app,indent=2)+"\n")
(src/"helpers/hooks/use-version-check.ts").write_text("import {useEffect} from 'react';\nexport function useVersionCheck({onVersionChecked}:{onVersionChecked:(available:boolean)=>void}) { useEffect(()=>{onVersionChecked(false)},[]); }\n")
(src/"helpers/hooks/use-ota-update.ts").write_text("export function useOtaUpdate(_options:{isVersionChecked:boolean;isNewVersionAvailable:boolean;onUpdateReady:()=>void}) { /* Standalone Span: no original OTA. */ }\n")
rep(src/"app/_layout.tsx","import '../layer-test/dump'; // TEMPORARY: layer-test harness, do not commit\n","")

# Remove only external example artwork; all app behavior and component source retained.
media_regex=re.compile(r"https://(?:heroui-assets\.nyc3\.cdn\.digitaloceanspaces\.com|img\.heroui\.chat)/[^\s'\"\x60<>]+")
remote={}
def local_media(m):
    url=m.group(0)
    if url not in remote:
        image=art(url,192,192 if "avatar" in url else 232)
        out=io.BytesIO();image.save(out,format="PNG",optimize=True)
        remote[url]="data:image/png;base64,"+base64.b64encode(out.getvalue()).decode()
    return remote[url]
for path in src.rglob("*"):
    if path.suffix not in {".tsx",".ts",".js",".jsx"}:continue
    s=path.read_text();nexts=media_regex.sub(local_media,s)
    if nexts!=s:path.write_text(nexts)
# Explicit storefront branding only (library import identifiers are unchanged).
for path in src.rglob("*.tsx"):
    s=path.read_text();nexts=s.replace("HeroUI Native OSS","Span").replace("HeroUI Native","Span").replace("Hero Paywall","Span Paywall")
    if nexts!=s:path.write_text(nexts)
data=src/"span-data";data.mkdir(exist_ok=True)
components=json.loads((span/"catalog/components.json").read_text())["components"]
snippets=json.loads((span/"packages/docs-web/src/snippets.json").read_text())
catalog_ids={row["id"] for row in components}
assert len(catalog_ids)==len(components) and catalog_ids==set(snippets),(len(catalog_ids),len(snippets))
framework_metadata={"flutter":"flutter","kotlin":"kotlin","swift":"swiftui"}
for component in components:
    entries=snippets[component["id"]]
    advertised={lang for lang,key in framework_metadata.items() if component.get(key)}
    assert isinstance(entries,dict) and set(entries)==advertised and advertised,(component["id"],advertised,set(entries))
    for lang,entry in entries.items():
        assert isinstance(entry,dict) and isinstance(entry.get("code"),str) and entry["code"].strip() and isinstance(entry.get("source"),str) and entry["source"],(component["id"],lang)
print("Documented source coverage: "+", ".join(f"{lang}={sum(lang in v for v in snippets.values())}" for lang in framework_metadata))
flutter_ids=json.loads(a.flutter_registry.read_text())
assert isinstance(flutter_ids,list) and len(flutter_ids)==len(set(flutter_ids))
assert all(isinstance(id,str) and re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*",id) for id in flutter_ids)
assert {"button","motion-button"}<=set(flutter_ids)
flutter_supported=sorted(set(flutter_ids)&catalog_ids)
(data/"flutter-registry.json").write_text(json.dumps(flutter_supported,indent=2)+"\n")
print(f"Actual Flutter native registry: {len(flutter_supported)} of {len(catalog_ids)} documented families")
for name,file in [("snippets.json",span/"packages/docs-web/src/snippets.json"),("components.json",span/"catalog/components.json"),("reference.json",span/"catalog/showcase-reference.json")]:shutil.copy2(file,data/name)
media_root=span/"packages/docs-web/public/native-videos";bundled=host/"span-native-media";bundled.mkdir(exist_ok=True)
manifest={"schemaVersion":1,"videos":[]}
if (media_root/"manifest.json").is_file():
    source=json.loads((media_root/"manifest.json").read_text());allowed={row["id"] for row in components}
    for entry in source.get("videos",[]):
        id=entry.get("componentId","")
        if entry.get("framework")!="swiftui" or id not in allowed:continue
        expected="swiftui/"+id+".mp4";clip=media_root/expected
        if entry.get("file")!=expected or not clip.is_file():continue
        if hashlib.sha256(clip.read_bytes()).hexdigest()!=entry.get("sha256"):continue
        destination=bundled/expected;destination.parent.mkdir(exist_ok=True);shutil.copy2(clip,destination);manifest["videos"].append(entry)
(data/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
head=subprocess.check_output(["git","-C",str(span),"rev-parse","HEAD"],text=True).strip()
def object_id(path):return subprocess.check_output(["git","-C",str(span),"rev-parse","HEAD:"+path],text=True).strip()
source_objects={"flutterPackageTree":object_id("packages/flutter"),"kotlinPackageTree":object_id("packages/kotlin"),"catalogBlob":object_id("catalog/components.json"),"sourceSnippetsBlob":object_id("packages/docs-web/src/snippets.json")}
focused={"variants":{"button":["sizes","variants","disabled-state","width-alignment","with-icons","icon-only"],"checkbox":["basic-usage","states"],"switch":["default","states"],"accordion":["default-variant","surface-variant","multiple-selection","without-separators"]},"source":{}}
reference=json.loads((data/"reference.json").read_text())
assert {row["spanComponentId"] for row in reference["components"]}<=catalog_ids
by_component={row["spanComponentId"]:{v["id"] for v in row["variantEntries"]} for row in reference["components"]}
for component,variants in focused["variants"].items():
    assert set(variants)<=by_component[component],(component,variants)
    assert len(set(variants))==len(variants),(component,variants)
for framework,name in [("flutter","focused_span_example.dart"),("kotlin","FocusedSpanExample.kt")]:
    focused["source"][framework]={"code":(overlay/name).read_text(),"source":f"https://github.com/rsmp15/span/blob/{head}/apps/showcase/{name}"}
(data/"focused.json").write_text(json.dumps(focused,indent=2)+"\n")
presentation=src/"components/component-presentation";shutil.copy2(overlay/"SpanFrameworkTabs.tsx",presentation/"SpanFrameworkTabs.tsx")
picker=presentation/"usage-variant-flatlist.tsx"
rep(picker,"import { useLingui } from '@lingui/react/macro';","import { useLingui } from '@lingui/react/macro';\nimport {usePathname} from 'expo-router';\nimport {SpanFrameworkTabs} from './SpanFrameworkTabs';")
rep(picker,"const [currentVariant, setCurrentVariant] = useState<UsageVariant>(data[0]!);","const [currentVariant, setCurrentVariant] = useState<UsageVariant>(data[0]!);\n  const componentId=usePathname().split('/').filter(Boolean).pop()??'button';")
rep(picker,"  return (\n    <>\n      <Animated.FlatList","  return (\n    <SpanFrameworkTabs componentId={componentId} referenceVariant={currentVariant?.value} referenceChoices={data.map(item=>({id:item.value,label:t(item.label)}))} onReferenceSelect={(id)=>{const index=data.findIndex(item=>item.value===id);if(index>=0){setCurrentVariant(data[index]!);scrollY.set(index*itemHeight);}}}>\n    <>\n      <Animated.FlatList")
rep(picker,"        ref={listRef}","        ref={listRef}\n        initialScrollIndex={Math.max(0,data.findIndex(item=>item.value===currentVariant?.value))}")
rep(picker,"    </>\n  );\n};","    </>\n    </SpanFrameworkTabs>\n  );\n};")
# Original 38 routes are preserved; append 68 families with genuine native examples and source.
list_path=src/"app/(home)/components/index.tsx"
rep(list_path,"import { COMPONENTS } from '../../../helpers/data/components';","import { COMPONENTS } from '../../../helpers/data/components';\nimport spanCatalog from '../../../span-data/components.json';")
rep(list_path,"  return (\n    <ScreenScrollView","  const referenceIds=new Set<string>(COMPONENTS.map(item=>item.path==='typography'?'text':item.path));\n  const extras=spanCatalog.components.filter(item=>!referenceIds.has(item.id));\n  return (\n    <ScreenScrollView")
rep(list_path,"      </ListGroup>\n    </ScreenScrollView>",'''
      </ListGroup>
      <View className="h-6" />
      <ListGroup>
        {extras.map((item,index)=>(
          <Fragment key={item.id}>
            {index>0&&<Separator className="mx-4 android:h-px android:opacity-40" />}
            <PressableFeedback animation={false} onPress={()=>router.push({pathname:'/components/span/[id]',params:{id:item.id}})}>
              <PressableFeedback.Scale>
                <ListGroup.Item disabled><ListGroup.ItemContent>
                  <ListGroup.ItemTitle className="font-normal">{item.id.replace(/-/g,' ').replace(/\\b\\w/g,c=>c.toUpperCase())}</ListGroup.ItemTitle>
                </ListGroup.ItemContent><ListGroup.ItemSuffix /></ListGroup.Item>
              </PressableFeedback.Scale>
            </PressableFeedback>
          </Fragment>
        ))}
      </ListGroup>
    </ScreenScrollView>''')
extra=src/"app/(home)/components/span";extra.mkdir(exist_ok=True);shutil.copy2(overlay/"SpanExtraRoute.tsx",extra/"[id].tsx")
rep(src/"app/(home)/index.tsx","count: COMPONENTS.length,",f"count: {len(components)},")
shutil.copy2(span/"NOTICE",host/"SPAN-NOTICE")
shutil.copy2(span/"packages/kotlin/LICENSE.beui-MIT",host/"SPAN-MOTION-LICENSE")
flutter_notice_root=host/"SPAN-FLUTTER-NOTICES"
for relative in ("packages/flutter","packages/flutter/example"):
    source_dir=span/relative
    destination=flutter_notice_root/("example" if relative.endswith("/example") else "package")
    destination.mkdir(parents=True,exist_ok=True)
    for notice in source_dir.iterdir():
        if notice.is_file() and ("LICENSE" in notice.name.upper() or "NOTICE" in notice.name.upper()):shutil.copy2(notice,destination/notice.name)
(host/"SPAN-SOURCE-PROVENANCE.json").write_text(json.dumps({"upstream":"https://github.com/heroui-inc/heroui-native","upstreamCommit":"13a45304e1996711ab0dc15f700d24d2027a5b6a","hostCommit":head,"sourceObjects":source_objects,"licensedSource":"Apache-2.0","referenceScreens":reference["referenceComponentCount"],"componentCatalogCount":len(components),"referenceVariantEntries":reference["referenceVariantEntryCount"],"flutterRegisteredCount":len(flutter_supported),"kotlinRegistry":"Resolved at runtime by SpanHost.getKotlinCatalog","replacedArtwork":assets,"replacedRemoteMedia":len(remote),"focusedReferenceVariants":focused["variants"],"scope":"Original RN reference app. Actual Flutter/Compose family previews and independently ported focused usages listed above. Swift source or verified iOS recording. No complete variant-level native parity claim."},indent=2)+"\n")
print(f"Prepared exact original Expo host: {reference['referenceComponentCount']} references, {len(components)} routes, {len(assets)} local illustrations, {len(remote)} replaced remote sample media")
