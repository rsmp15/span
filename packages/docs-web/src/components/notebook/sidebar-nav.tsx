// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/fumadocs/layouts/notebook/sidebar-nav.tsx
// Apache-2.0. Span changes: Reuse NodeLabel markup and flat navigation structure; local catalog replaces PageTree and platform hooks; only real pages are linked.
import {useState} from "react";
import {ChevronDown,Search} from "lucide-react";
import {catalog} from "../../catalog";
import {SidebarItem, SidebarSeparator} from "./sidebar";
type PageNode = {name:string; url:string};
function NodeLabel({node}: {node: PageNode}) {
  return (
    <>
      
      <span className="min-w-0 flex-1 truncate">{node.name}</span>
    </>
  );
}


function NodeList({nodes,current}: {nodes: PageNode[]; current: string}) {
  return nodes.map((node) => <SidebarItem key={node.url} href={node.url} data-active={node.url === current}><NodeLabel node={node}/></SidebarItem>);
}
export function SidebarNav({component,guide}: {component:string|null;guide?:string|null}) {
  const [query,setQuery]=useState("");
  const groups=catalog.categories.filter(c=>!c.id.startsWith("motion-")).map(c=>({title:c.title,items:c.items}));
  groups.push({title:"Motion",items:catalog.categories.filter(c=>c.id.startsWith("motion-")).flatMap(c=>c.items)});
  const needle=query.trim().toLowerCase();
  const current = component ? "?component="+component : "./";
  return <>
    <label className="span-find"><Search size={16} aria-hidden/><input type="search" placeholder="Find a component" aria-label="Find a component" value={query} onChange={event=>setQuery(event.target.value)}/></label>
    {!needle&&<>
    <SidebarSeparator>Getting started</SidebarSeparator>
    <SidebarItem href="./" data-active={!component&&!guide}>Overview</SidebarItem>
    {["flutter","swiftui","kotlin"].map((id,i)=><SidebarItem key={id} href={"?guide="+id} data-active={guide===id}>{["Flutter","SwiftUI","Kotlin Compose"][i]}</SidebarItem>)}
    <SidebarItem href="?guide=implementation" data-active={guide==="implementation"}>Implementation</SidebarItem>
    <SidebarItem href="?guide=performance" data-active={guide==="performance"}>Media performance</SidebarItem>
    <SidebarItem href="?guide=mcp" data-active={guide==="mcp"}>AI tools & MCP</SidebarItem>
    <SidebarItem href="?guide=licenses" data-active={guide==="licenses"}>Licenses</SidebarItem>
    <SidebarItem href="./#components">All Components</SidebarItem>
    </>}
    <SidebarSeparator>Components</SidebarSeparator>
    {groups.map(group=>{
      const list=group.items.filter(item=>(item.title+" "+item.name+" "+group.title).toLowerCase().includes(needle));
      if(!list.length)return null;
      return <details className="span-nav-group" key={group.title+Boolean(needle)} open={Boolean(needle)||list.some(item=>item.name===component)}>
        <summary>{group.title}<ChevronDown size={15} aria-hidden/></summary>
        <NodeList current={current} nodes={list.map(item=>({name:item.title.replace(/^Motion /,""),url:item.href}))}/>
      </details>;
    })}
    {needle&&!groups.some(g=>g.items.some(i=>(i.title+" "+i.name+" "+g.title).toLowerCase().includes(needle)))&&<p className="p-2 text-sm">No matching components.</p>}
  </>;
}
