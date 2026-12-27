import { test } from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';
import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js';
import { buildSnapshot, packageRoot } from '../src/data.mjs';

test('official SDK client performs MCP stdio handshake, lists and invokes read-only tools',async()=>{
  const client=new Client({name:'span-docs-integration-test',version:'1.0.0'});
  const transport=new StdioClientTransport({command:process.execPath,args:[process.env.SPAN_MCP_ENTRY??path.join(packageRoot,'src/server.mjs')]});
  await client.connect(transport);
  try {
    const snapshot=await buildSnapshot();
    const listed=await client.listTools();
    assert.equal(listed.tools.length,5);
    assert(listed.tools.every(t=>t.annotations.readOnlyHint&&t.annotations.destructiveHint===false));
    const call=async(name,args={})=>{
      const result=await client.callTool({name,arguments:args});
      assert(!result.isError,JSON.stringify(result));
      return JSON.parse(result.content[0].text);
    };
    const full=await call('span_list_components');
    assert.equal(full.count,snapshot.counts.families);
    assert.equal((await call('span_list_components',{family:'motion'})).count,62);
    const search=await call('span_search_components',{query:'motion checkbox',limit:10});
    assert.equal(search.components[0].id,'motion-checkbox');
    for (const framework of ['flutter','swiftui','kotlin']) {
      const got=await call('span_get_component',{id:'accordion',framework});
      const expected=snapshot.components.find(c=>c.id==='accordion').examples[framework];
      assert.equal(got.example.code,expected.code);
      assert.equal(got.example.source,expected.source);
      assert.equal(got.example.sha256,expected.sha256);
      if(expected.copyValidation)assert.deepEqual(got.example.copyValidation,expected.copyValidation);
      const setup=await call('span_get_setup',{framework});
      assert.equal(setup.framework,framework);
      if(snapshot.frameworks[framework].recommendedRevision)assert.equal(setup.recommendedRevision,snapshot.frameworks[framework].recommendedRevision);
      if(snapshot.frameworks[framework].separateCombinedPackage)assert.deepEqual(setup.separateCombinedPackage,snapshot.frameworks[framework].separateCombinedPackage);
    }
    for(const c of snapshot.components){for(const framework of ['flutter','swiftui','kotlin']){
      if(c.examples[framework]){
        const got=await call('span_get_component',{id:c.id,framework});
        const expected=c.examples[framework];
        assert.deepEqual(got.example,expected);
        assert.equal(got.setup.recommendedRevision,expected.installation.revision);
        assert.equal(got.setup.recommendedPackageSource,expected.installation.packageSource);
        assert.equal(got.setup.recommendedCheckout,expected.installation.steps[0].code);
        assert.deepEqual(got.setup.steps,expected.installation.steps);
        assert(got.setup.setupCode.includes(expected.installation.steps[1].code));
        if(framework==="kotlin")assert(got.setup.setupCode.includes('implementation(project(":span"))'));
        assert.equal(got.setup.config,snapshot.frameworks[framework].config);
        assert.equal(got.setup.implementation,snapshot.frameworks[framework].implementation);
      }
      else {const err=await client.callTool({name:'span_get_component',arguments:{id:c.id,framework}});assert.equal(err.isError,true);assert.match(err.content[0].text,/no verified/);}
    }}
    const repaired=await call('span_get_component',{id:'motion-wheel-picker',framework:'kotlin'});assert.ok(!repaired.example.code.includes('Unknown motion family'));assert.equal(repaired.example.copyValidation.sourceSha256,repaired.example.sha256);assert.equal((await call('span_get_design')).upstream.beui.license,'MIT');
    for (const args of [{id:'../LICENSE',framework:'flutter'},{id:'button',framework:'react'},{id:'button',framework:'flutter',path:'/etc/passwd'},{framework:'flutter'}]) {
      const err=await client.callTool({name:'span_get_component',arguments:args});
      assert.equal(err.isError,true);
    }
  } finally { await client.close(); }
});
