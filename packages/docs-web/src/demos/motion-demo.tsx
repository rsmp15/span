"use client";

// Independent React web references for public beUI Native motion families.
// Native design and behavior reference: starc007/beui-native @ 2398ef944a08417486b57e2882cb7d887a8b1c3e (MIT).
// Eight web counterparts use actual MIT source from starc007/ui-components; see source headers and LICENSE.
import {Children,useEffect,useRef,useState,type ReactNode} from "react";
import {AnimatedNumber} from "./motion-upstream/number";
import {BouncyAccordion} from "./motion-upstream/bouncy-accordion";
import {Input as BeInput} from "./motion-upstream/input";
import {ExpandableButton} from "./motion-upstream/expandable-control";
import {RadioGroup,RadioGroupItem} from "./motion-upstream/radio";
import {TextReveal} from "./motion-upstream/text-animation";
import {Card,CardHeader,CardTitle,CardDescription} from "./motion-upstream/card";
import {confetti} from "./motion-upstream/confetti";

const webSources:Record<string,string> = {
  "number": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/animated-number.tsx",
  "bouncy-accordion": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/bouncy-accordion.tsx",
  "input": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/input.tsx",
  "expandable-control": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/expandable-control.tsx",
  "radio": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/radio.tsx",
  "text-animation": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/text-reveal.tsx",
  "card": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/card.tsx",
  "confetti": "https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/components/motion/confetti.tsx"
};
export function motionWebSource(id:string) { return webSources[id.replace(/^motion-/,"")]; }
const initialItems=["Design","Build","Review"];
const presets=["Flutter","SwiftUI","Kotlin"];
const colors=["#2176ff","#ef5da8","#16a36a","#e89e25"];
const chartValues=[4,7,5,12,8,14,10];
const sampleText="A native interface that moves with intent. Review, build and verify each component.";
const fmt=(n:number)=>String(Math.round(n));
const panel=(children:ReactNode,extra="")=><div className={"motion-panel "+extra}>{children}</div>;
const stack=(children:ReactNode)=><div className="motion-stack">{Children.toArray(children)}</div>;

export function MotionDemo({id}:{id:string}){
  const name=id.replace(/^motion-/,"");
  const [status,setStatus]=useState("Ready");
  const [count,setCount]=useState(0);
  const [active,setActive]=useState(false);
  const [open,setOpen]=useState(false);
  const [visible,setVisible]=useState(true);
  const [amount,setAmount]=useState(50);
  const [input,setInput]=useState("");
  const [choice,setChoice]=useState("Flutter");
  const [picked,setPicked]=useState<string[]>([]);
  const [items,setItems]=useState(initialItems);
  const [messages,setMessages]=useState(["Let's make this easier to use.","Great, we can start with the design."]);
  const [color,setColor]=useState(colors[0]);
  const [variant,setVariant]=useState("Dots");
  const [stream,setStream]=useState(0);
  const [seed,setSeed]=useState(0);
  const origin=useRef<HTMLButtonElement>(null);
  const chat=useRef<HTMLDivElement>(null);
  useEffect(()=>{if(name==="message-scroller" && chat.current) chat.current.scrollTop=chat.current.scrollHeight;},[messages,name]);
  useEffect(()=>{
    if(name!=="streaming-response"||!active)return;
    const timer=window.setInterval(()=>setStream(n=>Math.min(sampleText.length,n+4)),55);
    return ()=>window.clearInterval(timer);
  },[active,name]);
  useEffect(()=>{
    if(name==="streaming-response"&&active&&stream>=sampleText.length){setActive(false);setStatus("Response complete");}
  },[active,name,stream]);
  const change=(text:string,fn?:()=>void)=>{fn?.();setStatus(text);};
  const action=(label:string,fn:()=>void,primary=true,extra="")=><button type="button" className={"motion-action "+(primary?"motion-primary ":"")+extra} data-motion-action={primary?"true":undefined} onClick={fn}>{label}</button>;
  const toggle=(off:string,on:string,symbol:string)=> <button type="button" className={"motion-action motion-toggle "+(active?"motion-active":"")} data-motion-action="true" aria-pressed={active} onClick={()=>change(active?off:on,()=>setActive(!active))}><span className="motion-symbol" aria-hidden>{symbol}</span>{active?on:off}</button>;
  const range=(label="Value",onChange?:(value:number)=>void)=><label className="motion-range-label">{label} <b>{amount}%</b><input aria-label={label} type="range" min={0} max={100} value={amount} onChange={e=>{const next=Number(e.target.value);setAmount(next);setStatus(label+": "+next+"%");onChange?.(next);}}/></label>;
  const textInput=(label:string,multiline=false)=>{
    const props={value:input,onChange:(e:React.ChangeEvent<HTMLInputElement|HTMLTextAreaElement>)=>{setInput(e.target.value);setStatus(e.target.value?"Entered "+e.target.value.length+" characters":"Ready");},placeholder:label,"aria-label":label};
    return multiline?<textarea {...props} rows={3} className="motion-input"/>:<input {...props} className="motion-input"/>;
  };
  const selectOptions=(options:string[],multiple=false)=><div className="motion-options" role="group" aria-label="Options">{options.map((item,i)=><button key={item} type="button" className={"motion-option "+((multiple?picked.includes(item):choice===item)?"motion-option-active":"")} data-motion-action={i===0?"true":undefined} aria-pressed={multiple?picked.includes(item):choice===item} onClick={()=>change(multiple?(picked.includes(item)?"Removed ":"Selected ")+item:"Selected "+item,()=>multiple?setPicked(old=>old.includes(item)?old.filter(x=>x!==item):[...old,item]):setChoice(item))}>{item}</button>)}</div>;
  const copy=async(value:string)=>{try{await navigator.clipboard.writeText(value);setStatus("Copied");}catch{setStatus("Clipboard unavailable");}};
  const modal=(title:string,content:ReactNode,kind="modal")=> <div className="motion-modal-demo">{action("Open "+title,()=>change("Opened "+title,()=>setOpen(true)))}{open&&<div className="motion-overlay" onClick={()=>change("Closed",()=>setOpen(false))}><section role="dialog" aria-label={title} className={"motion-dialog motion-"+kind} onClick={e=>e.stopPropagation()}><strong>{title}</strong>{content}{action("Close",()=>change("Closed",()=>setOpen(false)),false)}</section></div>}</div>;
  const bubbles=(values:string[])=> <div className="motion-chat" ref={chat}>{values.map((message,i)=><div key={i} className={"motion-bubble "+(i%2?"motion-bubble-out":"")}>{message}</div>)}</div>;
  const chart=(small=false)=> <div className="motion-chart"><svg viewBox="0 0 300 105" role="img" aria-label="Line chart"><path d="M10 91H290M10 58H290M10 25H290" stroke="currentColor" strokeOpacity=".13" strokeDasharray="4 4"/><polyline points={chartValues.map((v,i)=>[12+i*46,100-v*6].join(",")).join(" ")} fill="none" stroke="#287cff" strokeWidth={small?3:4} strokeLinejoin="round" strokeLinecap="round"/>{!small&&chartValues.map((v,i)=><circle key={i} cx={12+i*46} cy={100-v*6} r={count===i?6:3} fill={count===i?"#ef5da8":"#287cff"} onClick={()=>change("Point "+(i+1)+": "+v,()=>setCount(i))}/>)}</svg>{action(small?"Change sample":"Next data point",()=>change("Point "+((count+1)%chartValues.length+1)+": "+chartValues[(count+1)%chartValues.length],()=>setCount((count+1)%chartValues.length)))}</div>;
  let content:ReactNode;
  switch(name){
    case "add-to-cart":
      content=count===0?action("Add to cart",()=>change("Cart: 1 item",()=>setCount(1))):<div className="motion-row">{action("−",()=>change("Cart: "+(count-1),()=>setCount(Math.max(0,count-1))),false)}<b className="motion-number">{count}</b>{action("+",()=>change("Cart: "+(count+1),()=>setCount(count+1)))}</div>;break;
    case "agent-activity":
      content=stack([panel(<div className="motion-list">{["Read brief","Search sources","Build preview"].map((step,i)=><div key={step}><span className={i<count?"motion-ok":i===count?"motion-pulse":""}>{i<count?"✓":i===count?"●":"○"}</span> {step}</div>)}</div>),action("Next step",()=>change(count<3?"Completed: "+(count+1):"Restarted",()=>setCount((count+1)%4)))]);break;
    case "alert":
      content=stack([visible?panel(<div className="motion-row"><span className="motion-ok">✓</span><div className="motion-grow"><b>Changes saved</b><p>You're all set.</p></div>{action("Dismiss",()=>change("Alert dismissed",()=>setVisible(false)))}</div>):action("Show alert",()=>change("Alert visible",()=>setVisible(true)))]);break;
    case "animated-badge":
      content=stack([<div className={"motion-badge "+(active?"motion-ok":"motion-pulse")}>{active?"✓ Synced":"● Syncing"}</div>,action("Change status",()=>change(active?"Syncing":"Synced",()=>setActive(!active)))]);break;
    case "approval-card":
      content=panel(stack([<b>Publish update?</b>,<p>Review the changes before continuing.</p>,<div className="motion-row">{action("Approve",()=>change("Approved",()=>setChoice("Approved")))}{action("Reject",()=>change("Rejected",()=>setChoice("Rejected")),false)}</div>,<small>{choice==="Approved"||choice==="Rejected"?choice:"Awaiting approval"}</small>]));break;
    case "avatar-group":
      content=stack([<div className="motion-avatars">{["MC","KM","SL","AB","SQ"].slice(0,open?5:3).map((n,i)=><span key={n} style={{background:colors[i%4]}}>{n}</span>)}</div>,action(open?"Show less":"+2 more",()=>change(open?"Three avatars":"Five avatars",()=>setOpen(!open)))]);break;
    case "before-after":
      content=stack([<div className="motion-comparison"><div className="motion-landscape motion-before"><span>Before</span></div><div className="motion-landscape motion-after" style={{clipPath:"inset(0 "+(100-amount)+"% 0 0)"}}><span>After</span></div><i style={{left:amount+"%"}}/></div>,range("Comparison"),action("Reveal more",()=>change("Comparison: 75%",()=>setAmount(75)))]);break;
    case "bookmark-button":content=toggle("Bookmark","Bookmarked","▣");break;
    case "bottom-sheet":content=modal("Nearby places",<p>Choose a destination.</p>,"sheet");break;
    case "bouncy-accordion":
      content=<BouncyAccordion className="w-full" items={[{id:"one",title:"What is Span?",description:"A native, reusable component library."},{id:"two",title:"How does it work?",description:"Tap a row to reveal more."}]} onValueChange={v=>setStatus(v?"Expanded: "+v:"Collapsed")}/>;break;
    case "button":
      content=stack([<div className="motion-row">{action("Primary",()=>change("Pressed "+(count+1),()=>setCount(count+1)))}{action("Outline",()=>change("Pressed "+(count+1),()=>setCount(count+1)),false)}</div>,action(active?"Saved":"Save",()=>change(active?"Ready":"Saved",()=>setActive(!active)))]);break;
    case "card":
      content=<Card interactive selected={active} className="w-full"><CardHeader><CardTitle>Project card</CardTitle><CardDescription>Choose to select this card.</CardDescription></CardHeader><div className="px-4">{action(active?"Selected":"Select card",()=>change(active?"Deselected":"Selected",()=>setActive(!active)))}</div></Card>;break;
    case "checkbox":
      content=<label className="motion-check"><input type="checkbox" checked={active} onChange={e=>change(e.target.checked?"Accepted":"Not accepted",()=>setActive(e.target.checked))}/>Accept terms</label>;break;
    case "citations":
      content=panel(stack([<b>Sources</b>,...["Compose documentation","beUI Native motion","SwiftUI guide"].map((n,i)=>action(n,()=>change("Citation: "+n,()=>setChoice(n)),i===0)),<small>{presets.includes(choice)?"Choose a citation":choice}</small>]));break;
    case "code-block":
      content=panel(stack([<div className="motion-row"><b>example.ts</b>{action("Copy code",()=>void copy("const message = 'Span';"))}</div>,<pre className="motion-code">const message = "Span";{"\n"}console.log(message);</pre>]));break;
    case "color-picker":
      content=stack([<div className="motion-color" style={{background:color}}/>,<label className="motion-row">Color<input aria-label="Color" type="color" value={color} onChange={e=>{setColor(e.target.value);setStatus(e.target.value);}}/><code>{color}</code></label>,<div className="motion-row">{colors.map((c,i)=><button type="button" key={c} aria-label={"Color "+c} data-motion-action={i===1?"true":undefined} className="motion-swatch" style={{background:c}} onClick={()=>change(c,()=>setColor(c))}/>)}</div>]);break;
    case "confetti":
      content=<button ref={origin} type="button" className="motion-action motion-primary" data-motion-action="true" onClick={()=>{void confetti({origin:origin.current??undefined,count:70});change("Celebration "+(count+1),()=>setCount(count+1));}}>Celebrate 🎉</button>;break;
    case "copy-button":content=action(status==="Copied"?"Copied ✓":"Copy Span",()=>void copy("Span"));break;
    case "donut":
      content=stack([<div className="motion-donut" style={{background:"conic-gradient(#287cff "+amount+"%, var(--docs-divider) 0)"}}><span>{amount}%</span></div>,range("Progress"),action("Increase",()=>change("Progress: "+Math.min(100,amount+10)+"%",()=>setAmount(Math.min(100,amount+10))))]);break;
    case "expandable-control":
      content=<ExpandableButton icon={<span aria-hidden>↗</span>} label="Share" expanded={open} onExpandedChange={v=>change(v?"Expanded":"Collapsed",()=>setOpen(v))}/>;break;
    case "file-diff":
      content=panel(stack([<div className="motion-row"><b>Main.kt</b>{action(open?"Hide diff":"Show diff",()=>change(open?"Diff hidden":"Diff expanded",()=>setOpen(!open)))}</div>,<small>1 addition · 1 deletion</small>,open&&<pre className="motion-code"><span className="motion-danger">- old()</span>{"\n"}<span className="motion-ok">+ new()</span></pre> ]));break;
    case "follow-button":content=toggle("Follow","Following","+");break;
    case "image-generation":
      content=stack([<div className={"motion-image "+(active?"motion-landscape":"motion-loading-grid")}>{active?"Preview ready":"Generating sample"}</div>,<p>Quiet mountain landscape — local demo</p>,action(active?"Generate again":"Complete preview",()=>change(active?"Generating":"Preview complete",()=>setActive(!active)))]);break;
    case "image-viewer":
      content=stack([<div className={"motion-image motion-landscape-"+(count%2)} aria-label="Illustrated landscape"/>,modal("Image viewer",<div className="motion-stack"><div className={"motion-image motion-landscape-"+(count%2)}/>{action("Next image",()=>change("Image "+((count+1)%2+1),()=>setCount(count+1)),false)}</div>)]);break;
    case "input":
      content=<BeInput label="Email" placeholder="Enter email" value={input} onChange={v=>change(v?"Entered "+v.length+" characters":"Ready",()=>setInput(v))} success={input.includes("@")}/>;break;
    case "keypad":
      content=stack([<output className="motion-number">{input||"Enter PIN"}</output>,<div className="motion-keypad">{["1","2","3","4","5","6","7","8","9","0","⌫"].map((n,i)=><button key={n} className="motion-action" type="button" data-motion-action={i===0?"true":undefined} onClick={()=>{let next=n==="⌫"?input.slice(0,-1):(input+n).slice(0,6);setInput(next);setStatus(next?"PIN: "+next:"Empty");}}>{n}</button>)}</div>]);break;
    case "like-button":content=toggle("Like 128","Liked 129","♥");break;
    case "line-chart":content=chart();break;
    case "loader":
      content=stack([<div aria-label={variant+" loader"} className={"motion-loader motion-loader-"+variant.toLowerCase()+(active?" motion-paused":"")}><span/><span/><span/></div>,<small>{variant}</small>,action("Change loader",()=>{const variants=["Dots","Bars","Ring"];const next=variants[(variants.indexOf(variant)+1)%3];change("Loader: "+next,()=>setVariant(next));}),action(active?"Resume":"Pause",()=>change(active?"Running":"Paused",()=>setActive(!active)),false)]);break;
    case "loading-states":
      content=stack([<div className={"motion-shimmer "+(active?"motion-paused":"")}>{["Thinking","Planning","Working"][count%3]}</div>,<progress max={3} value={count%3+1}/>,action("Next phase",()=>change(["Thinking","Planning","Working"][(count+1)%3],()=>setCount(count+1))),action(active?"Resume":"Pause",()=>change(active?"Running":"Paused",()=>setActive(!active)),false)]);break;
    case "lock-toggle":content=toggle("Unlocked","Locked","▣");break;
    case "menu":
      content=stack([action("Open menu",()=>change(open?"Menu closed":"Menu open",()=>setOpen(!open))),open&&panel(selectOptions(["Edit","Share","Delete"]))]);break;
    case "message":content=stack([bubbles(messages),action("Receive message",()=>change("New message received",()=>setMessages([...messages,"Here is the next step."])))]);break;
    case "message-bubble":content=stack([bubbles(messages),action("Add reply",()=>change("Reply added",()=>setMessages([...messages,"Looks good!"])))]);break;
    case "message-scroller":content=stack([bubbles(messages),action("Add message",()=>change("Messages: "+(messages.length+1),()=>setMessages([...messages,"Message "+(messages.length+1)])))]);break;
    case "morphing-modal":content=modal("details",<p>This surface expands into a larger panel.</p>,"morph");break;
    case "multi-select":content=selectOptions(presets,true);break;
    case "mute-toggle":content=toggle("Unmuted","Muted","◖");break;
    case "notification-bell":
      content=stack([<button className="motion-bell" aria-label="Clear notifications" onClick={()=>change("Notifications cleared",()=>setCount(0))}>♢<b>{count}</b></button>,action("New notification",()=>change("Notifications: "+(count+1),()=>setCount(count+1)))]);break;
    case "number":content=stack([<AnimatedNumber className="motion-number" value={count} startOnView={false}/>,action("Increase",()=>change("Value: "+(count+127),()=>setCount(count+127)))]);break;
    case "otp-input":
      content=stack([<div className="motion-otp">{Array.from({length:6},(_,i)=><span key={i}>{input[i]||"·"}</span>)}</div>,<label>Verification code<input aria-label="Verification code" className="motion-input" inputMode="numeric" maxLength={6} value={input} onChange={e=>{const next=e.target.value.replace(/\D/g,"").slice(0,6);change(next.length===6?"Code complete":next.length+"/6 digits",()=>setInput(next));}}/></label>,action("Clear",()=>change("Code cleared",()=>setInput("")))]);break;
    case "prompt-input":
      content=stack([textInput("Ask anything",true),action("Send",()=>change(input?"Prompt sent":"Enter a prompt",()=>{if(input){setMessages([...messages,input]);setInput("");}})),<small>{messages.at(-1)}</small>]);break;
    case "radio":
      content=<RadioGroup value={choice} onValueChange={v=>change("Selected "+v,()=>setChoice(v))}>{presets.map(p=><RadioGroupItem key={p} value={p} label={p}/>)}</RadioGroup>;break;
    case "range-slider":content=stack([range("Range"),action("Set 75%",()=>change("Range: 75%",()=>setAmount(75)))]);break;
    case "select":content=stack([<label>Platform<select className="motion-input" value={choice} onChange={e=>change("Selected "+e.target.value,()=>setChoice(e.target.value))}>{presets.map(p=><option key={p}>{p}</option>)}</select></label>,action("Next option",()=>{const v=presets[(presets.indexOf(choice)+1)%3];change("Selected "+v,()=>setChoice(v));})]);break;
    case "slide-button":
      content=stack([<label className="motion-range-label">Slide to confirm<input aria-label="Slide to confirm" type="range" min={0} max={100} value={count} onChange={e=>{const n=Number(e.target.value);change(n===100?"Confirmed":"Slide: "+n+"%",()=>setCount(n));}}/></label>,<strong>{count===100?"✓ Confirmed":"Slide →"}</strong>,action("Reset slide",()=>change("Slide reset",()=>setCount(0)))]);break;
    case "sortable-stack":
      content=stack([<div className="motion-list">{items.map((item,i)=><div key={item} draggable onDragStart={e=>e.dataTransfer.setData("text/plain",String(i))} onDragOver={e=>e.preventDefault()} onDrop={e=>{const from=Number(e.dataTransfer.getData("text/plain"));const next=[...items];next.splice(i,0,next.splice(from,1)[0]);change("Reordered "+next.join(", "),()=>setItems(next));}}>☰ {item}</div>)}</div>,action("Move first to last",()=>change("Reordered",()=>setItems([...items.slice(1),items[0]])))]);break;
    case "sparkline":content=chart(true);break;
    case "star-rating":
      content=stack([<div role="group" aria-label="Rating" className="motion-rating">{[1,2,3,4,5].map(n=><button key={n} className={n<=count?"motion-star-on":""} type="button" data-motion-action={n===4?"true":undefined} aria-label={n+" stars"} aria-pressed={count===n} onClick={()=>change("Rated "+n+" stars",()=>setCount(n))}>★</button>)}</div>,<small>{count}/5 stars</small>]);break;
    case "streaming-response":
      content=stack([<div className="motion-bubble">{stream?sampleText.slice(0,stream):"Ready to stream"}{active&&<span className="motion-pulse"> ▌</span>}</div>,action(active?"Stop":"Stream response",()=>change(active?"Stopped":"Streaming",()=>{if(!active)setStream(0);setActive(!active);})),action("Copy",()=>void copy(sampleText),false)]);break;
    case "swipe-deck":
      content=stack([<div className="motion-deck" onPointerDown={e=>{e.currentTarget.setPointerCapture(e.pointerId);e.currentTarget.dataset.start=String(e.clientX);}} onPointerUp={e=>{const dx=e.clientX-Number(e.currentTarget.dataset.start);if(Math.abs(dx)>45)change(dx>0?"Accepted":"Skipped",()=>setItems(items.slice(1)));}}><span>{items[0]||"Deck empty"}</span></div>,<div className="motion-row">{action("Skip",()=>change("Skipped",()=>setItems(items.slice(1))))}{action("Accept",()=>change("Accepted",()=>setItems(items.slice(1))),false)}{action("Reset",()=>change("Deck reset",()=>setItems(initialItems)),false)}</div>]);break;
    case "swipeable-list":
      content=stack([<div className="motion-list">{items.map((item,i)=><div key={item} className="motion-row"><span className="motion-grow">{item}</span>{action("Remove "+item,()=>change("Removed "+item,()=>setItems(items.filter(x=>x!==item))),i===0)}</div>)}</div>,action("Reset list",()=>change("List reset",()=>setItems(initialItems)),false)]);break;
    case "switch":
      content=<button type="button" role="switch" aria-checked={active} aria-label="Notifications" data-motion-action="true" className={"motion-switch "+(active?"on":"")} onClick={()=>change(active?"Notifications off":"Notifications on",()=>setActive(!active))}><span/></button>;break;
    case "tabs":
      content=stack([<div role="tablist" className="motion-tabs">{presets.map((p,i)=><button type="button" key={p} role="tab" aria-selected={choice===p} data-motion-action={i===1?"true":undefined} className={choice===p?"selected":""} onClick={()=>change("Panel: "+p,()=>setChoice(p))}>{p}</button>)}</div>,<div role="tabpanel" className="motion-panel">Panel: {choice}</div>]);break;
    case "text-animation":
      content=stack([<TextReveal key={seed} text="Motion should feel alive." className="text-xl font-semibold"/>,action("Replay text",()=>change("Replay "+(seed+1),()=>setSeed(seed+1)))]);break;
    case "toast":
      content=stack([action("Show toast",()=>change("Toast shown",()=>setOpen(true))),open&&<div role="status" className="motion-toast"><b>Changes saved</b>{action("Dismiss",()=>change("Toast dismissed",()=>setOpen(false)),false)}</div>]);break;
    case "todo-list":
      content=panel(<div className="motion-list">{items.map((item,i)=><label key={item} className="motion-check"><input type="checkbox" data-motion-action={i===0?"true":undefined} checked={picked.includes(item)} onChange={()=>change(picked.includes(item)?"Reopened "+item:"Completed "+item,()=>setPicked(picked.includes(item)?picked.filter(x=>x!==item):[...picked,item]))}/>{item}</label>)}</div>);break;
    case "tool-approval":
      content=panel(stack([<b>terminal.run</b>,<p>Run local checks?</p>,<pre className="motion-code">gradle test</pre>,<div className="motion-row">{action("Approve",()=>change("Approved to run"))}{action("Deny",()=>change("Denied"),false)}</div>]));break;
    case "tool-result":
      content=panel(stack([<b>terminal.run</b>,<pre className="motion-code">{active?"Build completed.\n3 checks passed.":"Running checks…"}</pre>,action(active?"Retry":"Complete",()=>change(active?"Running":"Complete",()=>setActive(!active)))]));break;
    case "upvote-button":content=toggle("Upvote 412","Upvoted 413","↑");break;
    case "voice-orb":
      content=stack([<div className={"motion-orb "+(active?"motion-paused":"")} style={{transform:"scale("+(.6+amount/125)+")"}} aria-label="Voice activity"/>,range("Activity"),action(active?"Resume":"Pause",()=>change(active?"Voice active":"Voice paused",()=>setActive(!active)))]);break;
    case "wheel-picker":
      content=stack([<div className="motion-wheel" role="listbox" aria-label="Picker">{presets.map((p,i)=><button type="button" role="option" key={p} aria-selected={choice===p} data-motion-action={i===1?"true":undefined} className={choice===p?"selected":""} onClick={()=>change("Selected "+p,()=>setChoice(p))}>{p}</button>)}</div>,action("Next",()=>{const p=presets[(presets.indexOf(choice)+1)%3];change("Selected "+p,()=>setChoice(p));},false)]);break;
    default:throw Error("Unknown motion family: "+id);
  }
  return <div className="motion-reference" data-motion-family={name}>
    <div className="motion-content">{content}</div>
    <output aria-live="polite" className="motion-status" data-motion-status>{status}</output>
  </div>;
}
