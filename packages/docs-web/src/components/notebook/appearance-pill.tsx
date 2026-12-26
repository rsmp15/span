// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/docs-shell/appearance-pill.tsx
// Apache-2.0. Span changes: Retain appearance pill dimensions and mode-toggle styling; support actual dark/light preview themes only, remove design theme picker and HeroUI imagery.
import {cn} from "../../utils/cn";
export function AppearancePill({className,mode,setMode}: {className?:string;mode:"light"|"dark";setMode:(mode:"light"|"dark")=>void}) {
 return <div className={cn("docs-pill flex h-8 items-center gap-0.5 p-0.5",className)} data-appearance-pill="">
  <button className="docs-pill-segment h-7 w-[30px] min-w-0" aria-label={mode==="dark"?"Dark mode. Switch to light":"Light mode. Switch to dark"} onClick={()=>setMode(mode==="dark"?"light":"dark")}>{mode==="dark"?"☾":"☀"}</button>
  <span aria-hidden className="h-3 w-px shrink-0 bg-(--docs-divider)"/>
  <span className="px-2 text-xs">{mode==="dark"?"Dark":"Light"}</span>
 </div>;
}