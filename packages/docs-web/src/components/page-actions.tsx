"use client";
// Adapted PageActions interaction and prompt/Markdown affordances from HeroUI React docs:
// apps/docs/src/components/ai/page-actions.tsx, ai/prompts.ts, copy-prompt.tsx
// ce26c59bbf674e0c54ae48342c4068bc4c158d49 (Apache-2.0). Local Span exports; no hosted agent.
import {useState} from "react";
export function PageActions({title,framework,markdown}:{title:string;framework:string;markdown:string}){
  const [feedback,setFeedback]=useState("");const [open,setOpen]=useState(false);
  const prompt="Use Span's "+framework+" source-backed documentation for "+title+". Read "+new URL(markdown,typeof window==="undefined"?"https://example.invalid/":location.href).href+". Follow the exact pinned setup and import requirements. Use the actual component API and verify behavior on the target platform. Do not confuse the React web reference with native code or claim unpublished packages.";
  async function copy(text:string){try{await navigator.clipboard.writeText(text);setFeedback("Copied");}catch{setFeedback("Clipboard unavailable; open the document to select text");}}
  async function copyMd(){try{const r=await fetch(markdown);if(!r.ok)throw Error("document unavailable");await copy(await r.text());}catch{setFeedback("Markdown unavailable");}}
  return <div className="span-page-actions"><div className="span-actions-group"><button type="button" className="docs-pill docs-pill-segment h-8 px-3 text-xs" onClick={()=>copy(prompt)}>Copy prompt</button><button type="button" className="docs-pill docs-pill-segment h-8 px-3 text-xs" aria-label="More document actions" aria-expanded={open} onClick={()=>setOpen(v=>!v)}>⌄</button><a href={markdown} download className="docs-pill docs-pill-segment h-8 px-3 text-xs">Download MD</a></div>{open&&<div className="span-actions-menu"><button onClick={copyMd}>Copy Markdown</button><a href={markdown} target="_blank" rel="noreferrer">Open Markdown ↗</a><a href="?guide=mcp">AI & MCP setup →</a></div>}<span role="status" className="span-setup">{feedback}</span></div>;
}
