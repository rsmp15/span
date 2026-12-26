"use client";
import type {ComponentType} from "react";
import {useState} from "react";
import {MotionDemo,motionWebSource} from "./motion-demo";
import {Button,Card,Switch,Surface,Label,Description} from "@heroui/react";
import {Basic as AccordionDemo} from "./accordion";
import {Basic as AlertDemo} from "./alert";
import {Basic as AvatarDemo} from "./avatar";
import {Basic as SheetDemo} from "./sheet";
import {Basic as ButtonDemo} from "./button";
import {Default as CardDemo} from "./card";
import {Basic as CheckboxDemo} from "./checkbox";
import {ChipBasic as ChipDemo} from "./chip";
import {Default as CloseButtonDemo} from "./close-button";
import {Basic as DescriptionDemo} from "./description";
import {Default as ModalDemo} from "./modal";
import {Basic as FieldErrorDemo} from "./field-error";
import {Basic as InputDemo} from "./input";
import {Default as InputGroupDemo} from "./input-group";
import {Basic as InputOtpDemo} from "./input-otp";
import {Basic as LabelDemo} from "./label";
import {LinkBasic as LinkDemo} from "./link";
import {Default as ListBoxDemo} from "./list-box";
import {Default as DropdownDemo} from "./dropdown";
import {PopoverBasic as PopoverDemo} from "./popover";
import {Basic as RadioGroupDemo} from "./radio-group";
import ScrollShadowDemo from "./scroll-shadow";
import {Basic as SearchFieldDemo} from "./search-field";
import {Default as SelectDemo} from "./select";
import {Basic as SeparatorDemo} from "./separator";
import {Basic as SkeletonDemo} from "./skeleton";
import {Default as SliderDemo} from "./slider";
import {SpinnerBasic as SpinnerDemo} from "./spinner";
import {WithSubmenus as SubMenuDemo} from "./sub-menu";
import {Basic as SurfaceDemo} from "./surface";
import {Basic as SwitchDemo} from "./switch";
import {Basic as TabsDemo} from "./tabs";
import {TagGroupBasic as TagGroupDemo} from "./tag-group";
import {Default as TypographyDemo} from "./typography";
import {Basic as TextAreaDemo} from "./text-area";
import {Basic as TextFieldDemo} from "./text-field";
import {Default as ToastDemo} from "./toast";

// Independent web reference demos for native-only Span families where no equivalent upstream web demo exists.
function Independent({id}:{id:string}) {
 const [open,setOpen]=useState(false);
 if(id==="control-field")return <div className="flex w-full max-w-64 flex-col gap-3"><div className="flex items-center justify-between gap-4"><div><Label>Notifications</Label><Description>Allow updates</Description></div><Switch aria-label="Notifications" isSelected={open} onChange={setOpen}><Switch.Content><Switch.Control><Switch.Thumb/></Switch.Control></Switch.Content></Switch></div><p role="status" className="text-sm text-muted">Notifications {open ? "on" : "off"}</p></div>;
 if(id==="glass-view")return <div className="relative overflow-hidden w-64 rounded-2xl bg-linear-to-br from-blue-500 to-fuchsia-500 p-8"><div className="rounded-2xl border border-white/40 bg-white/25 p-6 text-white backdrop-blur-md">Frosted surface</div></div>;
 if(id==="portal")return <div className="relative w-64 min-h-32 text-center"><Button onPress={()=>setOpen(true)}>Show overlay</Button>{open?<div className="absolute inset-0 bg-black/35 flex items-center justify-center rounded-xl"><Surface className="p-4 rounded-xl"><p className="mb-3">Portal overlay</p><Button size="sm" onPress={()=>setOpen(false)}>Close</Button></Surface></div>:null}</div>;
 if(id==="pressable-feedback")return <Button onPress={()=>setOpen(!open)}>{open?"Pressed":"Press me"}</Button>;
 if(id==="theme-background")return <Surface className="w-64 rounded-2xl p-5"><Card><Card.Header><Card.Title>Theme background</Card.Title><Card.Description>Follows appearance</Card.Description></Card.Header></Card></Surface>;
 return <p>Web reference unavailable for this family.</p>;
}
const demos:Record<string,{Component:ComponentType<any>; source:string}> = {
  "accordion": {Component:AccordionDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/accordion/basic.tsx"},
  "alert": {Component:AlertDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/alert/basic.tsx"},
  "avatar": {Component:AvatarDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/avatar/basic.tsx"},
  "bottom-sheet": {Component:SheetDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/sheet/basic.tsx"},
  "button": {Component:ButtonDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/button/basic.tsx"},
  "card": {Component:CardDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/card/default.tsx"},
  "checkbox": {Component:CheckboxDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/checkbox/basic.tsx"},
  "chip": {Component:ChipDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/chip/basic.tsx"},
  "close-button": {Component:CloseButtonDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/close-button/default.tsx"},
  "description": {Component:DescriptionDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/description/basic.tsx"},
  "dialog": {Component:ModalDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/modal/default.tsx"},
  "field-error": {Component:FieldErrorDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/field-error/basic.tsx"},
  "input": {Component:InputDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input/basic.tsx"},
  "input-group": {Component:InputGroupDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input-group/default.tsx"},
  "input-otp": {Component:InputOtpDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input-otp/basic.tsx"},
  "label": {Component:LabelDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/label/basic.tsx"},
  "link-button": {Component:LinkDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/link/basic.tsx"},
  "list-group": {Component:ListBoxDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/list-box/default.tsx"},
  "menu": {Component:DropdownDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/dropdown/default.tsx"},
  "popover": {Component:PopoverDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/popover/basic.tsx"},
  "radio": {Component:RadioGroupDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/radio-group/basic.tsx"},
  "radio-group": {Component:RadioGroupDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/radio-group/basic.tsx"},
  "scroll-shadow": {Component:ScrollShadowDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/scroll-shadow/default.tsx"},
  "search-field": {Component:SearchFieldDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/search-field/basic.tsx"},
  "select": {Component:SelectDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/select/default.tsx"},
  "separator": {Component:SeparatorDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/separator/basic.tsx"},
  "skeleton": {Component:SkeletonDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/skeleton/basic.tsx"},
  "skeleton-group": {Component:SkeletonDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/skeleton/basic.tsx"},
  "slider": {Component:SliderDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/slider/default.tsx"},
  "spinner": {Component:SpinnerDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/spinner/basic.tsx"},
  "sub-menu": {Component:SubMenuDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/dropdown/with-submenus.tsx"},
  "surface": {Component:SurfaceDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/surface/basic.tsx"},
  "switch": {Component:SwitchDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/switch/basic.tsx"},
  "tabs": {Component:TabsDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/tabs/basic.tsx"},
  "tag-group": {Component:TagGroupDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/tag-group/basic.tsx"},
  "text": {Component:TypographyDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/typography/default.tsx"},
  "text-area": {Component:TextAreaDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/textarea/basic.tsx"},
  "text-field": {Component:TextFieldDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/textfield/basic.tsx"},
  "toast": {Component:ToastDemo,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/toast/default.tsx"},
};
export function getDemoSource(id:string){return id.startsWith("motion-") ? motionWebSource(id) : demos[id]?.source;}
export function WebDemo({id}:{id:string}) {
 if(id.startsWith("motion-")) return <div className="span-web-demo min-w-0 w-full flex justify-center items-center"><MotionDemo key={id} id={id}/></div>;
 const Demo=demos[id]?.Component;
 return <div className="span-web-demo min-w-0 w-full flex justify-center items-center" onClickCapture={e=>{const anchor=(e.target as HTMLElement).closest("a");if(anchor?.getAttribute("href")==="#") e.preventDefault();}}>{Demo?<Demo/>:<Independent id={id}/>}</div>;
}
