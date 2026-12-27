// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/fumadocs/layouts/notebook/index.tsx
// Apache-2.0. Span adds a local catalog, focus-managed search and navigation, and a wider overview.
import {useEffect,useRef,useState,type ReactNode} from "react";
import {Menu,PanelLeft,X} from "lucide-react";
import {LayoutBody} from "./client";
import {SidebarContent,SidebarViewport} from "./sidebar";
import {SidebarNav} from "./sidebar-nav";
import {SearchDialog} from "./search-dialog";

export function DocsLayout({actions,children,sidebarHeader,mobileTitle,component,guide}: {
  actions:ReactNode;children:ReactNode;sidebarHeader:ReactNode;mobileTitle:ReactNode;
  component:string|null;guide?:string|null;
}){
  const [collapsed,setCollapsed]=useState(false);
  const [mounted,setMounted]=useState(false);
  const [search,setSearch]=useState(false);
  const drawer=useRef<HTMLDialogElement>(null);
  const home=!component&&!guide;
  useEffect(()=>{
    function show(){drawer.current?.close();setSearch(true)}
    function shortcut(event:KeyboardEvent){
      if(event.key.toLowerCase()==="k"&&(event.ctrlKey||event.metaKey)){
        event.preventDefault();show();
      }
    }
    window.addEventListener("span:search",show);
    window.addEventListener("keydown",shortcut);
    const wide=matchMedia("(min-width:768px)");
    function close(){if(wide.matches)drawer.current?.close()}
    wide.addEventListener("change",close);
    return ()=>{
      window.removeEventListener("span:search",show);
      window.removeEventListener("keydown",shortcut);
      wide.removeEventListener("change",close);
    };
  },[]);
  const navigation=<SidebarViewport><SidebarNav component={component} guide={guide}/></SidebarViewport>;
  return <LayoutBody data-home={home} data-sidebar-hidden={collapsed}>
    <SidebarContent>
      <div data-sidebar-header="">{sidebarHeader}</div>
      {navigation}
    </SidebarContent>
    <dialog id="nd-sidebar-mobile" ref={drawer} aria-label="Span menu" onClick={e=>{
      if(e.target===drawer.current||(e.target as Element).closest("a"))drawer.current?.close();
    }}>
      <div className="mobile-rail">
        <div data-sidebar-header="">{sidebarHeader}
          <button type="button" aria-label="Close menu" onClick={()=>drawer.current?.close()}><X size={18}/></button>
        </div>
        {mounted&&navigation}
      </div>
    </dialog>
    <header id="nd-subnav" className="sticky top-0 z-30 flex h-14 items-center px-4 [grid-area:header] md:hidden">
      <div className="flex flex-1">{mobileTitle}</div>
      {actions}
      <button type="button" aria-label="Open menu" aria-haspopup="dialog" aria-controls="nd-sidebar-mobile"
        onClick={()=>{setMounted(true);drawer.current?.showModal()}}><Menu size={19}/></button>
    </header>
    <header id="nd-nav-actions" className="sticky top-0 z-30 col-[2/-1] row-[3] flex h-[64px] items-center justify-between self-start max-xl:row-[2] max-md:hidden">
      <div className="span-tabs">
        <button type="button" className="rail-toggle" aria-expanded={!collapsed} aria-controls="nd-sidebar"
          aria-label={collapsed?"Show sidebar":"Hide sidebar"} onClick={()=>setCollapsed(!collapsed)}><PanelLeft size={17}/></button>
        <a className="nav-overview" aria-current={home?"page":undefined} href="./">Overview</a>
        <a href="./#components">Components</a>
        <a href="./#setup">Quick start</a>
      </div>
      {actions}
    </header>
    {children}
    {search&&<SearchDialog onClose={()=>setSearch(false)}/>}
  </LayoutBody>;
}
