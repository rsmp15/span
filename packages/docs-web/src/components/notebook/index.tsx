// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/fumadocs/layouts/notebook/index.tsx
// Apache-2.0. Span changes: Preserve actual DocsLayout sidebar header/scroll viewport/mobile bar/actions placement and classes; replace provider/drawer with accessible static Vite state and remove HeroUI branding.
import type {ReactNode} from "react";
import {useState} from "react";
import {LayoutBody} from "./client";
import {SidebarContent,SidebarViewport} from "./sidebar";
import {SidebarNav} from "./sidebar-nav";
const ICON_BUTTON = "docs-pill docs-pill-segment inline-flex size-8 items-center justify-center [&_svg]:size-4";
export function DocsLayout({actions,children,sidebarHeader,mobileTitle,component,guide}: {actions:ReactNode;children:ReactNode;sidebarHeader:ReactNode;mobileTitle:ReactNode;component:string|null;guide?:string|null;}) {
  const [open,setOpen] = useState(false);
  return <LayoutBody>
    <SidebarContent>
      <div className="flex flex-col gap-4 px-1" data-sidebar-header="">{sidebarHeader}</div>
      <SidebarViewport><SidebarNav component={component} guide={guide}/></SidebarViewport>
    </SidebarContent>
    {open && <><button aria-label="Close navigation" className="fixed inset-0 z-40 bg-black/50" onClick={()=>setOpen(false)}/>
      <aside className="fixed inset-y-0 end-0 z-40 flex w-[85%] max-w-[320px] flex-col gap-4 bg-background px-3 pt-4">
        <div className="flex flex-col gap-4 px-1 pt-1.5" data-sidebar-header="">{sidebarHeader}</div>
        <button aria-label="Close menu" className={ICON_BUTTON+" absolute end-3 top-3"} onClick={()=>setOpen(false)}>×</button>
        <SidebarViewport><SidebarNav component={component} guide={guide}/></SidebarViewport>
      </aside></>}
    <header className="sticky top-(--fd-docs-row-1) z-30 flex h-14 items-center gap-2 bg-background px-4 [grid-area:header] md:hidden" id="nd-subnav">
      <div className="flex min-w-0 flex-1 items-center">{mobileTitle}</div>
      {actions}<button aria-label="Open menu" className={ICON_BUTTON} onClick={()=>setOpen(true)}>☰</button>
    </header>
    <div className="sticky top-(--fd-docs-row-2) z-30 col-[2/-1] row-[3] flex h-[72px] items-center justify-end self-start bg-background pe-10 after:pointer-events-none after:absolute after:inset-x-0 after:top-full after:h-4 after:bg-linear-to-b after:from-background after:to-transparent max-xl:row-[2] max-md:hidden" id="nd-nav-actions">{actions}</div>
    {children}
  </LayoutBody>;
}
