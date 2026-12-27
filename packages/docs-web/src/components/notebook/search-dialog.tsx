// Local, keyboard-accessible counterpart to HeroUI's public docs search dialog.
import {useEffect,useRef,useState} from "react";
import {ArrowRight,CornerDownLeft,Search,X} from "lucide-react";
import {destinations,matches,NodeLabel} from "./sidebar-nav";

export function SearchDialog({onClose}:{onClose:()=>void}){
  const dialog=useRef<HTMLDialogElement>(null);
  const [query,setQuery]=useState("");
  const [index,setIndex]=useState(0);
  const result=destinations.filter(node=>matches(node,query));
  if(query.trim()){
    const key=query.trim().toLowerCase();
    const score=(n:typeof result[number])=>n.name.toLowerCase()===key?0:n.name.toLowerCase().startsWith(key)?1:2;
    result.sort((a,b)=>score(a)-score(b));
  }
  useEffect(()=>{
    const el=dialog.current!;
    el.showModal();
    el.querySelector("input")!.focus();
    return ()=>el.close();
  },[]);
  useEffect(()=>{
    dialog.current?.querySelector('[aria-selected="true"]')?.scrollIntoView({block:"nearest"});
  },[index,query]);
  return <dialog ref={dialog} aria-label="Search Span" className="span-palette" onCancel={onClose}
    onClick={e=>{if(e.target===dialog.current)onClose()}}>
    <div className="palette-inner">
      <div className="palette-field">
        <Search size={19} aria-hidden/>
        <input type="text" autoComplete="off" role="combobox" aria-label="Search docs and components"
          placeholder="Search docs and components" aria-controls="span-results" aria-expanded="true"
          aria-activedescendant={result.length?"span-option-"+index:undefined} value={query}
          onChange={e=>{setQuery(e.target.value);setIndex(0)}}
          onKeyDown={e=>{
            if(e.nativeEvent.isComposing||!result.length)return;
            if(e.key==="ArrowDown"||e.key==="ArrowUp"){
              e.preventDefault();
              setIndex((index+result.length+(e.key==="ArrowDown"?1:-1))%result.length);
            }else if(e.key==="Enter"){
              e.preventDefault();
              window.location.assign(result[index].url);
              onClose();
            }
          }}/>
        <button type="button" aria-label="Close search" onClick={onClose}><X size={17}/></button>
      </div>
      <div id="span-results" role="listbox" aria-label="Search results">
        {result.map((node,i)=><a key={node.url} id={"span-option-"+i} role="option" tabIndex={-1}
          aria-selected={index===i} href={node.url} onClick={onClose}>
          <NodeLabel node={node}/><small>{node.group}</small><ArrowRight size={15} aria-hidden/>
        </a>)}
      </div>
      {!result.length&&<p role="status">No results. Try a component or SDK name.</p>}
      <footer><span>{result.length} {result.length===1?"result":"results"}</span><kbd>↑</kbd><kbd>↓</kbd> Navigate <kbd><CornerDownLeft size={12}/></kbd> Open</footer>
    </div>
  </dialog>;
}
