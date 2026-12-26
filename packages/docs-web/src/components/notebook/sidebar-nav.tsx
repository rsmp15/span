// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/fumadocs/layouts/notebook/sidebar-nav.tsx
// Apache-2.0. Span changes: Reuse NodeLabel markup and flat navigation structure; local catalog replaces PageTree and platform hooks; only real pages are linked.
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
  const current = component ? "?component="+component : "./";
  return <>
    <SidebarSeparator>Getting Started</SidebarSeparator>
    <SidebarItem href="./" data-active={!component&&!guide}>Overview</SidebarItem>
    {["flutter","swiftui","kotlin"].map((id,i)=><SidebarItem key={id} href={"?guide="+id} data-active={guide===id}>{["Flutter","SwiftUI","Kotlin Compose"][i]}</SidebarItem>)}
    <SidebarItem href="?guide=implementation" data-active={guide==="implementation"}>Implementation</SidebarItem>
    <SidebarItem href="?guide=performance" data-active={guide==="performance"}>Media performance</SidebarItem>
    <SidebarItem href="?guide=mcp" data-active={guide==="mcp"}>AI tools & MCP</SidebarItem>
    <SidebarItem href="?guide=licenses" data-active={guide==="licenses"}>Licenses</SidebarItem>
    <SidebarItem href="./#components">All Components</SidebarItem>
    <SidebarSeparator>Components</SidebarSeparator>
    {catalog.categories.map(category => <section key={category.id}>
      <SidebarSeparator>{category.title}</SidebarSeparator>
      <NodeList current={current} nodes={category.items.map(item=>({name:item.title,url:item.href}))}/>
    </section>)}
  </>;
}
