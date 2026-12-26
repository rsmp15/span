"use client";
import type {ComponentType} from "react";
import {useState} from "react";
import {Button,Card,Switch,Surface,Label,Description} from "@heroui/react";
import {Basic as Accordion} from "./accordion";
import {Basic as Alert} from "./alert";
import {Basic as Avatar} from "./avatar";
import {Basic as Sheet} from "./sheet";
import {Basic as Button} from "./button";
import {Default as Card} from "./card";
import {Basic as Checkbox} from "./checkbox";
import {ChipBasic as Chip} from "./chip";
import {Default as CloseButton} from "./close-button";
import {Basic as Description} from "./description";
import {Default as Modal} from "./modal";
import {Basic as FieldError} from "./field-error";
import {Basic as Input} from "./input";
import {Default as InputGroup} from "./input-group";
import {Basic as InputOtp} from "./input-otp";
import {Basic as Label} from "./label";
import {LinkBasic as Link} from "./link";
import {Default as ListBox} from "./list-box";
import {Default as Dropdown} from "./dropdown";
import {PopoverBasic as Popover} from "./popover";
import {Basic as RadioGroup} from "./radio-group";
import ScrollShadow from "./scroll-shadow";
import {Basic as SearchField} from "./search-field";
import {Default as Select} from "./select";
import {Basic as Separator} from "./separator";
import {Basic as Skeleton} from "./skeleton";
import {Default as Slider} from "./slider";
import {SpinnerBasic as Spinner} from "./spinner";
import {WithSubmenus as SubMenu} from "./sub-menu";
import {Basic as Surface} from "./surface";
import {Basic as Switch} from "./switch";
import {Basic as Tabs} from "./tabs";
import {TagGroupBasic as TagGroup} from "./tag-group";
import {Default as Typography} from "./typography";
import {Basic as TextArea} from "./text-area";
import {Basic as TextField} from "./text-field";
import {Default as Toast} from "./toast";

// Independent web reference demos for native-only Span families where no equivalent upstream web demo exists.
function Independent({id}:{id:string}) {
 const [open,setOpen]=useState(false);
 if(id==="control-field")return <div className="flex w-full max-w-64 items-center justify-between gap-4"><div><Label>Notifications</Label><Description>Allow updates</Description></div><Switch><Switch.Control><Switch.Thumb/></Switch.Control></Switch></div>;
 if(id==="glass-view")return <div className="relative overflow-hidden w-64 rounded-2xl bg-linear-to-br from-blue-500 to-fuchsia-500 p-8"><div className="rounded-2xl border border-white/40 bg-white/25 p-6 text-white backdrop-blur-md">Frosted surface</div></div>;
 if(id==="portal")return <div className="relative w-64 min-h-32 text-center"><Button onPress={()=>setOpen(true)}>Show overlay</Button>{open?<div className="absolute inset-0 bg-black/35 flex items-center justify-center rounded-xl"><Surface className="p-4 rounded-xl"><p className="mb-3">Portal overlay</p><Button size="sm" onPress={()=>setOpen(false)}>Close</Button></Surface></div>:null}</div>;
 if(id==="pressable-feedback")return <Button onPress={()=>setOpen(!open)}>{open?"Pressed":"Press me"}</Button>;
 if(id==="theme-background")return <Surface className="w-64 rounded-2xl p-5"><Card><Card.Header><Card.Title>Theme background</Card.Title><Card.Description>Follows appearance</Card.Description></Card.Header></Card></Surface>;
 return <p>Web reference unavailable for this family.</p>;
}
const demos:Record<string,{Component:ComponentType<any>; source:string}> = {
  "accordion": {Component:Accordion,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/accordion/basic.tsx"},
  "alert": {Component:Alert,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/alert/basic.tsx"},
  "avatar": {Component:Avatar,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/avatar/basic.tsx"},
  "bottom-sheet": {Component:Sheet,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/sheet/basic.tsx"},
  "button": {Component:Button,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/button/basic.tsx"},
  "card": {Component:Card,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/card/default.tsx"},
  "checkbox": {Component:Checkbox,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/checkbox/basic.tsx"},
  "chip": {Component:Chip,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/chip/basic.tsx"},
  "close-button": {Component:CloseButton,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/close-button/default.tsx"},
  "description": {Component:Description,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/description/basic.tsx"},
  "dialog": {Component:Modal,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/modal/default.tsx"},
  "field-error": {Component:FieldError,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/field-error/basic.tsx"},
  "input": {Component:Input,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input/basic.tsx"},
  "input-group": {Component:InputGroup,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input-group/default.tsx"},
  "input-otp": {Component:InputOtp,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input-otp/basic.tsx"},
  "label": {Component:Label,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/label/basic.tsx"},
  "link-button": {Component:Link,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/link/basic.tsx"},
  "list-group": {Component:ListBox,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/list-box/default.tsx"},
  "menu": {Component:Dropdown,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/dropdown/default.tsx"},
  "popover": {Component:Popover,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/popover/basic.tsx"},
  "radio": {Component:RadioGroup,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/radio-group/basic.tsx"},
  "radio-group": {Component:RadioGroup,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/radio-group/basic.tsx"},
  "scroll-shadow": {Component:ScrollShadow,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/scroll-shadow/default.tsx"},
  "search-field": {Component:SearchField,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/search-field/basic.tsx"},
  "select": {Component:Select,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/select/default.tsx"},
  "separator": {Component:Separator,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/separator/basic.tsx"},
  "skeleton": {Component:Skeleton,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/skeleton/basic.tsx"},
  "skeleton-group": {Component:Skeleton,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/skeleton/basic.tsx"},
  "slider": {Component:Slider,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/slider/default.tsx"},
  "spinner": {Component:Spinner,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/spinner/basic.tsx"},
  "sub-menu": {Component:SubMenu,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/dropdown/with-submenus.tsx"},
  "surface": {Component:Surface,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/surface/basic.tsx"},
  "switch": {Component:Switch,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/switch/basic.tsx"},
  "tabs": {Component:Tabs,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/tabs/basic.tsx"},
  "tag-group": {Component:TagGroup,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/tag-group/basic.tsx"},
  "text": {Component:Typography,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/typography/default.tsx"},
  "text-area": {Component:TextArea,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/textarea/basic.tsx"},
  "text-field": {Component:TextField,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/textfield/basic.tsx"},
  "toast": {Component:Toast,source:"https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/toast/default.tsx"},
};
export function getDemoSource(id:string){return demos[id]?.source;}
export function WebDemo({id}:{id:string}) {
 const Demo=demos[id]?.Component;
 return <div className="span-web-demo min-w-0 w-full flex justify-center items-center" onClickCapture={e=>{const anchor=(e.target as HTMLElement).closest("a");if(anchor?.getAttribute("href")==="#") e.preventDefault();}}>{Demo?<Demo/>:<Independent id={id}/>}</div>;
}
