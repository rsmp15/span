// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/components-index/component-tile.tsx
// Apache-2.0. Span changes: Remove Pro-only links/status/video branch, use plain anchors and first-party screenshots generated from actual React web reference previews. Original tile/frame JSX and layout classes are retained.
"use client";

import type {CatalogItem} from "../../catalog";
import {useEffect,useRef,useState,type ReactNode,type CSSProperties} from "react";
import {nativeFrameworkLabels,type NativeFramework,type NativeVideoEntry} from "../../native-video-manifest";
import {DemoFrame} from "../demo-frame";
import presentationEvents from "../../native-presentation-events.json";
import type {NativeStillEntry} from "../native-still-preview";

function TileLink({
  children,
  className,
  item,
  href,
}: {
  children: ReactNode;
  className?: string;
  item: CatalogItem;
  href?:string;
}) {
  return <a className={className} href={href||item.href}>{children}</a>;
}

/** A component card on the components index and in Related Components. */
export function ComponentTile({item,entry,framework,still}: {item: CatalogItem;entry?:NativeVideoEntry;framework:NativeFramework;still?:NativeStillEntry}) {
  const stage=useRef<HTMLDivElement>(null);
  const [visible,setVisible]=useState(false),[hovered,setHovered]=useState(false),[focused,setFocused]=useState(false),[reduced,setReduced]=useState(true),[failed,setFailed]=useState(false),[animationFailed,setAnimationFailed]=useState(false);
  const [stillThumbFailed,setStillThumbFailed]=useState(false),[stillOriginalFailed,setStillOriginalFailed]=useState(false);
  useEffect(()=>{setFailed(false);setAnimationFailed(false);},[entry?.thumbnail?.poster.file]);
  useEffect(()=>{setStillThumbFailed(false);setStillOriginalFailed(false);},[still?.thumbnail?.file,still?.file]);
  useEffect(()=>{
    const query=window.matchMedia("(prefers-reduced-motion: reduce)");
    const update=()=>setReduced(query.matches);
    update();query.addEventListener("change",update);return ()=>query.removeEventListener("change",update);
  },[]);
  useEffect(()=>{
    if(!stage.current)return;
    if(!("IntersectionObserver" in window)){setVisible(true);return;}
    const observer=new IntersectionObserver(([e])=>setVisible(e.isIntersecting&&e.intersectionRatio>=.15),{threshold:[0,.15]});
    observer.observe(stage.current);return ()=>observer.disconnect();
  },[]);
  const thumbnail=entry?.thumbnail;
  const useNative=Boolean(entry&&thumbnail&&!failed);
  const animate=useNative&&Boolean(thumbnail?.animation)&&visible&&!reduced&&!animationFailed&&(hovered||focused);
  const media=animate?thumbnail?.animation:thumbnail?.poster;
  const optimizedStill=Boolean(still?.thumbnail&&!stillThumbFailed);
  const stillMedia=optimizedStill?still?.thumbnail:still;
  const guide=entry&&presentationEvents.find(event=>event.componentId===item.name&&event.framework===entry.framework&&event.sourceSha256===entry.sha256&&event.basis==="observed-response");
  const guided=Boolean(animate&&guide);
  const suppliedBezel=entry?.device.platform==="ios";
  const guidedOrigin=guide?{"--thumb-focus-x":((suppliedBezel ? .053333+.893333*guide.x:guide.x)*100)+"%","--thumb-focus-y":((suppliedBezel ? .025+.95*guide.y:guide.y)*100)+"%"}:{};

  const link=item.href+(framework!=="flutter"||item.nativeOnly?"&framework="+framework:"");
  const title = (
    <span className="order-1 flex h-5 min-w-0 items-center gap-2 text-sm font-medium text-(--docs-fg) sm:order-2">
      <span className="truncate">{item.title}</span>
    </span>
  );

  return (
    <div ref={stage} onPointerEnter={()=>setHovered(true)} onPointerLeave={()=>setHovered(false)} onFocus={()=>setFocused(true)} onBlur={()=>setFocused(false)}>
    <TileLink className="group flex flex-col gap-[9px] rounded-[18px]" item={item} href={link}>
      {title}
      <DemoFrame
        className="order-2 transition-opacity duration-150 group-hover:opacity-85 sm:order-1"
        size="sm"
        stageClassName="h-[300px]"
      >
        {useNative&&entry&&media ? <>
          <div className="native-thumbnail-stage" data-device-platform={entry.device.platform}>
            <div className="native-thumbnail-phone" data-guided-thumb={guided?"true":"false"} data-supplied-bezel={suppliedBezel?"true":undefined} style={{aspectRatio:suppliedBezel?"1350/2760":media.width+"/"+media.height,...guidedOrigin} as CSSProperties}>
              <div className="native-device-screen">{visible&&<img alt="" data-native-thumbnail={animate?"animated":"poster"} className="block size-full object-contain" height={media.height} width={media.width} loading="lazy" decoding="async" src={"./native-videos/"+media.file} onError={()=>animate?setAnimationFailed(true):setFailed(true)}/>}</div>{visible&&entry.device.platform==="ios"&&<img className="native-device-bezel" src="./frames/user-iphone-bezel.png" alt="" aria-hidden="true" loading="lazy" decoding="async"/>}
            </div>
          </div>
          <span aria-hidden="true" className="absolute bottom-2 left-2 rounded-md bg-black/75 px-2 py-1 text-xs text-white">{nativeFrameworkLabels[entry.framework]} {entry.interaction.startsWith("Native example presentation")?"native presentation":"native recording"}{guided?" · guided focus":animate?" · animated thumbnail":""}</span>
        </> : still ? <div className="native-thumbnail-stage" data-device-platform={still.device.platform}>
          <div className="native-thumbnail-phone" data-supplied-bezel={still.device.platform==="ios"?"true":undefined} style={{aspectRatio:still.device.platform==="ios"?"1350/2760":still.width+"/"+still.height}}>
            <div className="native-device-screen">{visible&&stillMedia&&!stillOriginalFailed&&<img alt="" data-native-still-thumbnail={optimizedStill?"optimized":"original"} className="block size-full object-contain" width={stillMedia.width} height={stillMedia.height} loading="lazy" decoding="async" src={"./native-stills/"+stillMedia.file} onError={()=>optimizedStill?setStillThumbFailed(true):setStillOriginalFailed(true)}/>} {visible&&stillOriginalFailed&&<span className="flex size-full items-center justify-center px-2 text-center text-xs text-(--docs-fg-muted)">Native still unavailable</span>}</div>{visible&&still.device.platform==="ios"&&<img className="native-device-bezel" src="./frames/user-iphone-bezel.png" alt="" aria-hidden="true" loading="lazy" decoding="async"/>}
          </div><span aria-hidden="true" className="absolute bottom-2 left-2 rounded-md bg-black/75 px-2 py-1 text-xs text-white">{nativeFrameworkLabels[framework]} native screenshot</span>
        </div> : item.media ? <>
        <img
          alt=""
          className="absolute inset-0 block size-full object-contain dark:hidden"
          height={594}
          loading="lazy"
          src={item.media.light}
          width={874}
        />
        <img
          alt=""
          className="absolute inset-0 hidden size-full object-contain dark:block"
          height={594}
          loading="lazy"
          src={item.media.dark}
          width={874}
        />
        </> : <div className="flex flex-col items-center justify-center size-full px-4 text-center gap-2 text-(--docs-fg-muted)" data-native-only-tile><strong>{nativeFrameworkLabels[framework]}</strong><span>{item.availableFrameworks?.includes(framework)?"Source available · native recording pending":"Native source not available for this framework"}</span>{!item.availableFrameworks?.includes(framework)&&<small>Available: {item.availableFrameworks?.map(f=>nativeFrameworkLabels[f]).join(", ")}</small>}</div>}
      </DemoFrame>
    </TileLink>
    </div>
  );
}
