"use client";

import {forwardRef,useEffect,useImperativeHandle,useRef,type VideoHTMLAttributes} from "react";
import geometry from "../film-geometry.json";

// Both pieces come from the exact supplied bezel. The aperture fills its interior,
// including any island. This is an alpha silhouette, never a color key on app UI.
let silhouette:Promise<HTMLCanvasElement>|undefined;
function phoneMask(){
  return silhouette??=Promise.all(["bezel","native-island-screen-mask"].map(async name=>{
    const image=new Image();
    image.src="./frames/user-iphone-"+name+".png";
    await image.decode();
    return image;
  })).then(([bezel,screen])=>{
    const mask=document.createElement("canvas");
    mask.width=1350;mask.height=2760;
    const context=mask.getContext("2d")!;
    context.drawImage(bezel,0,0);
    context.drawImage(screen,72,69);
    return mask;
  });
}

// Keep the same MP4 and playhead during a theme change. In dark mode composite
// its central 960px column using the renderer's exact geometry and frame clock.
// The full 1920x1080 light-grey master remains downloadable.
const even=(x:number)=>Math.sign(x)*2*Math.round(Math.abs(x)/2);
type Props=Omit<VideoHTMLAttributes<HTMLVideoElement>,"src"> & {file:string};
export const FilmVideo=forwardRef<HTMLVideoElement,Props>(function FilmVideo({file,...props},ref){
  const video=useRef<HTMLVideoElement>(null);
  const layer=useRef<HTMLCanvasElement>(null);
  useImperativeHandle(ref,()=>video.current!,[]);
  useEffect(()=>{
    const v=video.current!,canvas=layer.current!,stage=canvas.parentElement!;
    const track=(geometry as Record<string,number[]>)[file];
    if(!track)return;
    const [count,zoom,offset]=track;
    let active=false,disposed=false,callback:number|undefined;
    let mask:HTMLCanvasElement|undefined;
    const nativeClock=typeof v.requestVideoFrameCallback==="function";
    function paint(t:number){
      if(!active||!mask||v.readyState<2||v.videoWidth!==1920||v.videoHeight!==1080)return;
      const ctx=canvas.getContext("2d");
      if(!ctx)return;
      const i=Math.min(count-1,Math.max(0,Math.round(t*60)));
      const a=Math.max(0,Math.min(1,(i-60)/48,(count-1-i)/48));
      const ease=1-(1-a)**3;
      const h=even(996*(1+(zoom-1)*ease)),w=even(1350*h/2760);
      const x=even((960-w)/2),y=even((1080-h)/2+offset*ease);
      ctx.globalCompositeOperation="copy";
      ctx.drawImage(mask,x,y,w,h);
      ctx.globalCompositeOperation="source-in";
      ctx.drawImage(v,480,0,960,1080,0,0,960,1080);
      if(!stage.hasAttribute("data-composited"))stage.dataset.composited="true";
    }
    function stop(){
      if(callback===undefined)return;
      if(nativeClock)v.cancelVideoFrameCallback(callback);
      else cancelAnimationFrame(callback);
      callback=undefined;
    }
    function schedule(){
      if(!active||callback!==undefined||v.paused||v.ended)return;
      const draw=(seconds:number)=>{callback=undefined;paint(seconds);schedule()};
      callback=nativeClock?v.requestVideoFrameCallback((_,frame)=>draw(frame.mediaTime)):requestAnimationFrame(()=>draw(v.currentTime));
    }
    const sync=()=>{paint(v.currentTime);if(v.paused)stop();else schedule()};
    function theme(){
      active=document.documentElement.classList.contains("dark")&&!document.hidden;
      if(!active){stop();stage.removeAttribute("data-composited");return}
      phoneMask().then(shape=>{if(!disposed&&active){mask=shape;sync()}}).catch(()=>{ /* The MP4 works independently. */ });
    }
    const observer=new MutationObserver(theme);
    observer.observe(document.documentElement,{attributes:true,attributeFilter:["class"]});
    const events=["loadeddata","playing","pause","seeked"];
    events.forEach(event=>v.addEventListener(event,sync));
    document.addEventListener("visibilitychange",theme);
    theme();
    return ()=>{
      disposed=true;active=false;stop();observer.disconnect();
      stage.removeAttribute("data-composited");
      document.removeEventListener("visibilitychange",theme);
      events.forEach(event=>v.removeEventListener(event,sync));
    };
  },[file]);
  return <div className="film-screen">
    <video ref={video} {...props} src={"./demos/"+file} playsInline loop muted/>
    <canvas ref={layer} aria-hidden="true" width={960} height={1080}/>
  </div>;
});
