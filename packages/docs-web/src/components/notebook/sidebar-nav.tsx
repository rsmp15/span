// Navigation structure adapted from HeroUI (Apache-2.0).
// https://github.com/heroui-inc/heroui/blob/2f0574b11c95be4b67361c28a0d6f7c05f7fcd9b/apps/docs/src/components/fumadocs/layouts/notebook/sidebar-nav.tsx
// Span uses a shared, local search index and typed SVG labels for its native catalog.
import {useState} from "react";
import {ChevronDown,Search} from "lucide-react";
import {catalog,catalogCount} from "../../catalog";
import {SidebarItem,SidebarSeparator} from "./sidebar";
import {NavIcon} from "./nav-icon";

const sections=[
  ["overview","Overview","./"],
  ["setup","Quick start","./#setup"],
  ["flutter","Flutter","?guide=flutter"],
  ["swiftui","SwiftUI","?guide=swiftui"],
  ["kotlin","Kotlin Compose","?guide=kotlin"],
  ["implementation","Implementation","?guide=implementation"],
  ["performance","Media performance","?guide=performance"],
  ["mcp","AI tools & MCP","?guide=mcp"],
  ["licenses","Licenses","?guide=licenses"],
  ["components","All components","./#components"],
].map(([id,name,url])=>({id,name,url,group:"Docs"}));
const categories=catalog.categories;
const groups=[...categories.filter(c=>!c.id.startsWith("motion-")),{
  id:"motion",title:"Motion",items:categories.filter(c=>c.id.startsWith("motion-")).flatMap(c=>c.items),
}].map(g=>({...g,items:g.items.map(c=>({id:c.name,name:c.title.replace(/^Motion /,""),url:c.href,group:g.title}))}));
export const destinations=[...sections,...groups.flatMap(g=>g.items)];
export type PageNode=typeof destinations[number];
export const matches=(node:PageNode,query:string)=>query.toLowerCase().trim().split(/\s+/).every(
  word=>(node.name+" "+node.id+" "+node.group).toLowerCase().includes(word)
);

export function NodeLabel({node}:{node:PageNode}){
  return <><NavIcon id={node.id}/><span className="nav-label">{node.name}</span></>;
}
function NavLink({node,current}:{node:PageNode;current:string}){
  const active=node.url===current;
  return <SidebarItem href={node.url} data-active={active} aria-current={active?"page":undefined}>
    <NodeLabel node={node}/>{node.id==="components"&&<small>{catalogCount}</small>}
  </SidebarItem>;
}

export function SidebarNav({component,guide}:{component:string|null;guide?:string|null}){
  const [query,setQuery]=useState("");
  const current=component?"?component="+component:guide?"?guide="+guide:"./";
  const filtering=!!query.trim();
  const docs=sections.filter(node=>matches(node,query));
  const lists=groups.map(g=>({...g,items:g.items.filter(node=>matches(node,query))})).filter(g=>g.items.length);
  return <nav aria-label="Documentation" className="span-navigation">
    <label className="span-find"><Search size={16} aria-hidden/><input type="search" placeholder="Filter navigation" aria-label="Find a component" value={query} onChange={event=>setQuery(event.target.value)}/></label>
    {docs.length>0&&<SidebarSeparator>Getting started</SidebarSeparator>}
    {docs.map(node=><NavLink key={node.url} node={node} current={current}/>)}
    {lists.length>0&&<SidebarSeparator>Components</SidebarSeparator>}
    {lists.map(group=><details key={group.id+filtering} className="span-nav-group" open={filtering||group.items.some(n=>n.id===component)}>
      <summary><NavIcon id={group.id}/><span className="nav-label">{group.title}</span><ChevronDown className="disclosure" size={14} aria-hidden/></summary>
      {group.items.map(node=><NavLink key={node.url} node={node} current={current}/>)}
    </details>)}
    {!docs.length&&!lists.length&&<p className="p-2 text-sm" role="status">No matches. Try “switch”.</p>}
  </nav>;
}
