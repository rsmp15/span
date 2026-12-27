# Span local MCP

A real **read-only**, offline stdio Model Context Protocol server for Span's
catalog families and available source-backed Flutter / SwiftUI / Kotlin examples, setup
instructions, and upstream license provenance. It never executes snippets,
writes files, reads arbitrary user paths, starts browsers or accesses a network.

## Install and connect

Use Node 22 or newer. In this directory (or the extracted ZIP):

```sh
npm install --ignore-scripts
npm start
```

Use the exact absolute path to `src/server.mjs` in an MCP client that supports
local stdio; do not include angle brackets literally.

```json
{"mcpServers":{"span":{"command":"node","args":["/absolute/path/to/span-mcp/src/server.mjs"]}}}
```

The server uses official `@modelcontextprotocol/sdk` v1.32.0 and the legacy
stdio protocol negotiated by compatible MCP clients. An MCP host without a
local stdio process feature cannot connect directly. The source checkout
uses fixed catalog and snippet files; the distributed ZIP includes an immutable
snapshot of the same data. npm only installs dependencies; Span itself is
not published as an npm package and no credentials or API tokens are required.

Tools: `span_list_components`, `span_search_components`,
`span_get_component` (id and framework: flutter|swiftui|kotlin),
`span_get_setup`, `span_get_design`. Unknown IDs, extra fields and invalid
frameworks return explicit errors. Only stdout JSON-RPC is emitted.

The 133 families expose 399 examples. Call `span_get_component` with an ID
and framework, then use `example.installation` to get the exact package
revision, dependencies, source filename and launcher. Use `example.code`
for the full file. `example.copyValidation` links to the native results and
includes SHA-256 digests for both code and setup. The default framework setup
can use a different revision.

Run `npm test` in the source checkout to exercise the SDK's actual stdio client
and all documentation exports. A static browser cannot run a local MCP server,
and the ZIP does not install the native toolkit into a project on its own.

## Licensing and scope

Root Apache-2.0 LICENSE and NOTICE plus public MIT notices are included in
the ZIP. Source and library provenance are preserved; this is not a registry
release, not a complete independent component API specification, and not a
claim of exact upstream frame or production parity. No application-specific
or user-supplied assets are included or relicensed by this bundle.
