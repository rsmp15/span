"use client";

import type {CSSProperties,ReactNode} from "react";

/** Exact owner-supplied hardware presentation asset; it never implies the recording's runtime device. */
export const suppliedDeviceBezel="./frames/user-iphone-bezel.png";
const frameAspect="1350/2760";
const apertureRatio=1206/2622;
type Props={kind:"gallery"|"detail";sourceWidth:number;sourceHeight:number;sourcePlatform:"ios"|"android";framed?:boolean;guided?:boolean;style?:CSSProperties;children:ReactNode};
export function NativeDeviceFrame({kind,sourceWidth,sourceHeight,sourcePlatform,framed=true,guided=false,style,children}:Props){
 const ratio=sourceWidth/sourceHeight;
 // Fit the unchanged native source inside the actual 1206×2622 transparent screen aperture. Never stretch or crop at rest.
 const fit:CSSProperties=!framed?{width:"100%",height:"100%"}:ratio<=apertureRatio?{width:(ratio/apertureRatio*100)+"%",height:"100%"}:{width:"100%",height:(apertureRatio/ratio*100)+"%"};
 return <div className={kind==="gallery"?"native-thumbnail-phone":"native-phone-frame"} data-supplied-bezel={framed?"true":"false"} data-presentation-frame={framed?"provided":"unframed"} data-source-platform={sourcePlatform} data-guided-thumb={kind==="gallery"?(guided?"true":"false"):undefined} style={{aspectRatio:framed?frameAspect:sourceWidth+"/"+sourceHeight,...style}}>
  <div className="native-device-screen"><div className="native-device-content" style={fit}>{children}</div></div>
  {framed&&<img className="native-device-bezel" src={suppliedDeviceBezel} alt="" aria-hidden="true" width={1350} height={2760} loading={kind==="gallery"?"lazy":"eager"} decoding="async" data-owner-supplied-bezel/>}
 </div>;
}
