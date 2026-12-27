// Adapted from HeroUI's docs actions (Apache-2.0). Span links to its own AI guide and repository.
import {useEffect,useState} from "react";
import {ArrowUpRight, Moon, Search, Sparkles, Sun} from "lucide-react";

export function DocsActions({mode,setMode}:{mode:"light"|"dark";setMode:(mode:"dark"|"light")=>void}){
  const [modifier,setModifier]=useState("Ctrl");
  useEffect(()=>{if(/Mac|iPad|iPhone/.test(navigator.platform))setModifier("⌘")},[]);
  const dark=mode==="dark";
  const themeLabel=dark?"Dark mode. Switch to light":"Light mode. Switch to dark";
  return <div className="span-actions">
    <button type="button" aria-label="Search catalog" aria-haspopup="dialog" aria-keyshortcuts="Meta+k Control+k"
      onClick={()=>window.dispatchEvent(new Event("span:search"))} className="search-trigger">
      <Search size={16}/><span>Search docs</span><kbd>{modifier} K</kbd>
    </button>
    <a href="?guide=mcp" aria-label="AI tools" title="AI tools & MCP"><Sparkles size={16}/><span>AI tools</span></a>
    <a href="https://github.com/rsmp15/span" className="repo-link" aria-label="GitHub" title="Span on GitHub">
      GitHub <ArrowUpRight size={14}/>
    </a>
    <button type="button" title={themeLabel} aria-label={themeLabel} onClick={()=>setMode(dark?"light":"dark")}>
      {dark?<Moon size={17}/>:<Sun size={17}/>}
    </button>
  </div>;
}
