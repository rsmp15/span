// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/components-index/component-tile.tsx
// Apache-2.0. Span changes: Remove Pro-only links/status/video branch, use plain anchors and first-party screenshots generated from actual React web reference previews. Original tile/frame JSX and layout classes are retained.
"use client";

import type {CatalogItem} from "../../catalog";
import {useEffect,useRef,useState,type ReactNode} from "react";
import {nativeFrameworkLabels,type NativeFramework,type NativeVideoEntry} from "../../native-video-manifest";
import {DemoFrame} from "../demo-frame";
import {FilmVideo} from "../film-video";
import type {NativeStillEntry} from "../native-still-preview";
import {NativeDeviceFrame} from "../native-device-frame";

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
export function ComponentTile({item,entry,framework,still,framed=true,playing=false}: {playing?:boolean;item: CatalogItem;entry?:NativeVideoEntry;framework:NativeFramework;still?:NativeStillEntry;framed?:boolean}) {
  const stage=useRef<HTMLDivElement>(null);
  const player=useRef<HTMLVideoElement>(null);
  const [visible,setVisible]=useState(false),[failed,setFailed]=useState(false);
  const [filmFailed,setFilmFailed]=useState(false),[animationFailed,setAnimationFailed]=useState(false);
  const [stillThumbFailed,setStillThumbFailed]=useState(false),[stillOriginalFailed,setStillOriginalFailed]=useState(false);
  useEffect(()=>{setFailed(false);setFilmFailed(false);setAnimationFailed(false);},[entry?.file]);
  useEffect(()=>{setStillThumbFailed(false);setStillOriginalFailed(false);},[still?.thumbnail?.file,still?.file]);
  useEffect(()=>{
    if(!stage.current)return;
    if(!("IntersectionObserver" in window)){setVisible(true);return;}
    const observer=new IntersectionObserver(([e])=>setVisible(e.isIntersecting&&e.intersectionRatio>=.15),{threshold:[0,.15]});
    observer.observe(stage.current);return ()=>observer.disconnect();
  },[]);
  const thumbnail=entry?.thumbnail;
  const useNative=Boolean(entry&&thumbnail&&!failed);
  const useFilm=Boolean(entry&&framed&&!filmFailed);
  const animate=useNative&&!framed&&Boolean(thumbnail?.animation)&&visible&&playing&&!animationFailed;
  useEffect(()=>{
    const video=player.current;
    if(!video)return;
    if(visible&&playing)void video.play().catch(()=>{/* Native autoplay policy can leave the first frame paused. */});
    else video.pause();
    return ()=>video.pause();
  },[visible,playing,useFilm,entry?.file]);
  const media=animate?thumbnail?.animation:thumbnail?.poster;
  const optimizedStill=Boolean(still?.thumbnail&&!stillThumbFailed);
  const stillMedia=optimizedStill?still?.thumbnail:still;
  const link=item.href+(framework!=="flutter"||item.nativeOnly?"&framework="+framework:"");
  const title = (
    <span className="gallery-caption order-1 sm:order-2">
      <span>{item.title.replace(/^Motion /,"")}</span>
      {useFilm&&entry&&<small>{nativeFrameworkLabels[entry.framework]} · {entry.device.platform==="ios"?"iOS":"Android"}</small>}
    </span>
  );

  return (
    <div ref={stage} className="gallery-card" data-demo={useFilm?entry?.file:undefined}>
    <TileLink className="group flex flex-col gap-[9px] rounded-[18px]" item={item} href={link}>
      {title}
      <DemoFrame
        className="order-2 sm:order-1"
        size="sm"
        stageClassName="gallery-stage"
      >
        {useFilm&&entry ? (
          visible&&<FilmVideo key={entry.file} ref={player} file={entry.file} preload="auto"
            aria-label={item.title+" in "+nativeFrameworkLabels[entry.framework]} onError={()=>setFilmFailed(true)}/>
        ) : useNative&&entry&&media ? <>
          <div className="native-thumbnail-stage" data-device-platform={entry.device.platform}>
            <NativeDeviceFrame kind="gallery" framed={framed} sourceWidth={media.width} sourceHeight={media.height} sourcePlatform={entry.device.platform} sourceTheme={entry.theme} sourceIdentity={entry.sha256}>
              {visible&&<img alt="" data-native-thumbnail={animate?"animated":"poster"} className="block size-full object-contain" height={media.height} width={media.width} loading="lazy" decoding="async" src={"./native-videos/"+media.file} onError={()=>animate?setAnimationFailed(true):setFailed(true)}/>}
            </NativeDeviceFrame>
          </div>
          <span aria-hidden="true" className="absolute bottom-2 left-2 rounded-md bg-black/75 px-2 py-1 text-xs text-white">{nativeFrameworkLabels[entry.framework]} · {entry.device.platform==="ios"?"iOS":"Android"} </span>
        </> : still ? <div className="native-thumbnail-stage" data-device-platform={still.device.platform}>
          <NativeDeviceFrame kind="gallery" framed={framed} sourceWidth={stillMedia?.width??still.width} sourceHeight={stillMedia?.height??still.height} sourcePlatform={still.device.platform} sourceIdentity={still.sha256}>
            {visible&&stillMedia&&!stillOriginalFailed&&<img alt="" data-native-still-thumbnail={optimizedStill?"optimized":"original"} className="block size-full object-contain" width={stillMedia.width} height={stillMedia.height} loading="lazy" decoding="async" src={"./native-stills/"+stillMedia.file} onError={()=>optimizedStill?setStillThumbFailed(true):setStillOriginalFailed(true)}/>} {visible&&stillOriginalFailed&&<span className="flex size-full items-center justify-center px-2 text-center text-xs text-(--docs-fg-muted)">Native still unavailable</span>}
          </NativeDeviceFrame><span aria-hidden="true" className="absolute bottom-2 left-2 rounded-md bg-black/75 px-2 py-1 text-xs text-white">{nativeFrameworkLabels[framework]} · {still.device.platform==="ios"?"iOS":"Android"} native screenshot</span>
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
        </> : <div className="flex flex-col items-center justify-center size-full px-4 text-center gap-2 text-(--docs-fg-muted)" data-native-only-tile><strong>{nativeFrameworkLabels[framework]}</strong><span>{item.availableFrameworks?.includes(framework)?"View code":"View other platforms"}</span>{!item.availableFrameworks?.includes(framework)&&<small>Available: {item.availableFrameworks?.map(f=>nativeFrameworkLabels[f]).join(", ")}</small>}</div>}
      </DemoFrame>
    </TileLink>
    </div>
  );
}
