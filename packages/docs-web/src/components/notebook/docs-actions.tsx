// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/docs-shell/docs-actions.tsx
// Apache-2.0. Span changes: Retain actual action container spacing/pill classes; replace external HeroUI search/agent/language controls with functional Span catalog search, GitHub link, and color mode.
import {cn} from "../../utils/cn";
import {AppearancePill} from "./appearance-pill";
const ICON_BUTTON = "docs-pill docs-pill-segment size-8 min-w-0 [&_svg]:size-4";
export function DocsActions({className,mode,setMode}: {className?:string;mode:"dark"|"light";setMode:(mode:"dark"|"light")=>void}) {
  return <div className={cn("flex items-center gap-2",className)}>
    <button aria-label="Search catalog" title="Search catalog" className={ICON_BUTTON} onClick={()=>{const search=document.querySelector<HTMLInputElement>('input[aria-label="Search components"]');if(search){search.focus();search.scrollIntoView({block:"center"});}else location.href="./?search=1";}}><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"><circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 5 5"/></svg></button>
    <a href="?guide=mcp" aria-label="AI tools" title="AI tools & MCP" className={ICON_BUTTON}>AI</a>
    <a href="https://github.com/rsmp15/span" className="docs-pill docs-pill-segment h-8 gap-1.5 px-3 text-xs font-medium [&_svg]:size-3.5">GitHub ↗</a>
    <AppearancePill mode={mode} setMode={setMode}/>
  </div>;
}
