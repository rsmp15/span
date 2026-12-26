// Serve exact static production output with real byte-range HTTP behavior for browser testing.
import http from "node:http";
import path from "node:path";
import {createReadStream} from "node:fs";
import {stat} from "node:fs/promises";
import {fileURLToPath} from "node:url";
const root=fileURLToPath(new URL("../out/",import.meta.url));
const port=Number(process.argv[2]??8766);
const types={".html":"text/html; charset=utf-8",".js":"application/javascript; charset=utf-8",".css":"text/css; charset=utf-8",".json":"application/json; charset=utf-8",".png":"image/png",".webp":"image/webp",".jpg":"image/jpeg",".svg":"image/svg+xml",".ico":"image/x-icon",".mp4":"video/mp4",".webm":"video/webm",".woff2":"font/woff2",".md":"text/markdown; charset=utf-8",".txt":"text/plain; charset=utf-8",".zip":"application/zip"};
http.createServer(async(req,res)=>{
 try{
  if(req.method!=="GET"&&req.method!=="HEAD"){res.writeHead(405);res.end();return;}
  const pathname=decodeURIComponent(new URL(req.url??"/","http://127.0.0.1").pathname);
  let target=path.resolve(root,"."+pathname),safeRoot=path.resolve(root);
  if(target!==safeRoot&&!target.startsWith(safeRoot+path.sep)){res.writeHead(403);res.end();return;}
  let info=await stat(target);
  if(info.isDirectory()){target=path.join(target,"index.html");info=await stat(target);}
  if(!info.isFile()){res.writeHead(404);res.end();return;}
  const size=info.size,headers={"Content-Type":types[path.extname(target).toLowerCase()]??"application/octet-stream","Accept-Ranges":"bytes","Content-Length":size,"Cache-Control":"no-cache"};
  let start=0,end=size-1,status=200;
  if(req.headers.range){
    const match=/^bytes=(\d*)-(\d*)$/.exec(req.headers.range);
    if(!match||(!match[1]&&!match[2])){res.writeHead(416,{"Content-Range":"bytes */"+size});res.end();return;}
    if(match[1]===""){const suffix=Number(match[2]);start=Math.max(0,size-suffix);}
    else {start=Number(match[1]);end=match[2]?Math.min(size-1,Number(match[2])):size-1;}
    if(!Number.isSafeInteger(start)||!Number.isSafeInteger(end)||start<0||start>=size||end<start){res.writeHead(416,{"Content-Range":"bytes */"+size});res.end();return;}
    status=206;headers["Content-Range"]="bytes "+start+"-"+end+"/"+size;headers["Content-Length"]=end-start+1;
  }
  res.writeHead(status,headers);
  if(req.method==="HEAD"||size===0){res.end();return;}
  createReadStream(target,{start,end}).on("error",()=>res.destroy()).pipe(res);
 }catch(e){res.writeHead(e?.code==="ENOENT"?404:400);res.end();}
}).listen(port,"127.0.0.1",()=>console.log("Span static output "+port));
