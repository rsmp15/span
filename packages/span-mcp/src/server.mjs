import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { ListToolsRequestSchema, CallToolRequestSchema } from '@modelcontextprotocol/sdk/types.js';
import { loadSnapshot, summary, search, familyNames, frameworks } from './data.mjs';

const snapshot=await loadSnapshot();
const framework={type:'string',enum:['flutter','swiftui','kotlin']};
const family={type:'string',enum:familyNames};
const annotations={readOnlyHint:true,destructiveHint:false,idempotentHint:true,openWorldHint:false};
const schema=(properties,required=[])=>({type:'object',properties,required,additionalProperties:false});
const tool=(name,description,inputSchema)=>({name,description,inputSchema,annotations});
const tools=[
  tool('span_list_components','List the actual native Span component families and available frameworks, optionally filter by family.',schema({family})),
  tool('span_search_components','Search component IDs by words (e.g. motion checkbox); return exact catalog matches and verification labels.',schema({query:{type:'string',minLength:1,maxLength:128},family,limit:{type:'integer',minimum:1,maximum:snapshot.components.length}},['query'])),
  tool('span_get_component','Get the exact source-backed example for a catalog component ID and selected framework, setup and source provenance.',schema({id:{type:'string',minLength:1,maxLength:100},framework},['id','framework'])),
  tool('span_get_setup','Get source package setup, build requirements and implementation location for one framework.',schema({framework},['framework'])),
  tool('span_get_design','Get source-backed semantic design metadata, scope and licensing/provenance.',schema({}))
];
function validate(args,s) {
  if (!args||typeof args!=='object'||Array.isArray(args)) throw new Error('Arguments must be an object.');
  for (const k of Object.keys(args)) if (!Object.hasOwn(s.properties,k)) throw Error('Unknown argument: '+k);
  for (const k of s.required) if (!Object.hasOwn(args,k)) throw Error('Missing required argument: '+k);
  for (const [k,v] of Object.entries(args)) {
    const r=s.properties[k];
    if(r.type==='string'&&(typeof v!=='string'||v.length<(r.minLength??0)||v.length>(r.maxLength??Infinity))) throw Error('Invalid '+k);
    if(r.type==='integer'&&(!Number.isInteger(v)||v<(r.minimum??-Infinity)||v>(r.maximum??Infinity))) throw Error('Invalid '+k);
    if(r.enum&&!r.enum.includes(v)) throw Error('Invalid '+k+'; allowed: '+r.enum.join(', '));
  }
}
const server=new Server({name:'span-local-docs',version:'0.1.0'},{capabilities:{tools:{}}});
server.setRequestHandler(ListToolsRequestSchema,async()=>({tools}));
server.setRequestHandler(CallToolRequestSchema,async ({params})=>{
  try {
    const definition=tools.find(t=>t.name===params.name);
    if(!definition) throw Error('Unknown tool: '+params.name);
    const a=params.arguments??{};validate(a,definition.inputSchema);
    let result;
    switch(params.name) {
      case 'span_list_components': result={count:snapshot.components.filter(c=>!a.family||c.family===a.family).length,components:snapshot.components.filter(c=>!a.family||c.family===a.family).map(summary)};break;
      case 'span_search_components': result={query:a.query,components:search(snapshot,a.query,a.family,a.limit??20)};break;
      case 'span_get_component': {
        const c=snapshot.components.find(c=>c.id===a.id);
        if(!c) throw Error('Unknown component ID: '+a.id+'; use span_search_components.');
        if(!c.examples[a.framework])throw Error(c.id+' has no verified '+a.framework+' source yet. Available frameworks: '+Object.keys(c.examples).join(', '));
        const example=c.examples[a.framework];
        const {installation}=example;
        const framework=frameworks[a.framework];
        // span_get_setup still documents general framework use. A specific
        // example must point to its own package and matching launcher.
        const setup={...framework,...installation,
          setupCode:a.framework==="kotlin"
            ?installation.steps.slice(1,-1).map(step=>"// "+step.label+"\n"+step.code).join("\n\n")
            :installation.steps[1].code,
          install:installation.instruction, recommendedRevision:installation.revision,
          recommendedCheckout:installation.steps[0].code, recommendedPackageSource:installation.packageSource};
        result={id:c.id,title:c.title,family:c.family,framework:a.framework,example,setup,
          upstream:c.upstream,docsRevision:snapshot.docsRevision,scope:snapshot.scope};
        break;
      }
      case 'span_get_setup': result={framework:a.framework,...snapshot.frameworks[a.framework],scope:snapshot.scope};break;
      case 'span_get_design': result={principles:['Semantic light/dark tokens','Real platform-native controls and state','Use source examples and explicit verification labels; do not infer variant or frame parity.'],frameworks:snapshot.frameworks,upstream:snapshot.upstream,scope:snapshot.scope};break;
    }
    return {content:[{type:'text',text:JSON.stringify(result,null,2)}]};
  } catch(e){return {isError:true,content:[{type:'text',text:String(e.message??e)}]};}
});
await server.connect(new StdioServerTransport());
