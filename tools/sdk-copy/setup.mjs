// Generate the actual launch code shown in the docs, without npm dependencies.
import {readFileSync} from "node:fs";
import {exampleSetup} from "../../packages/docs-web/src/example-setup.mjs";

const entries = JSON.parse(readFileSync(new URL("../../packages/docs-web/src/snippets.json", import.meta.url)));
const sdk = process.argv[2];
const framework = sdk === "swift" ? "swiftui" : sdk;
const installation = Object.fromEntries(Object.entries(entries).map(([id, row]) =>
  [id, exampleSetup(framework, id, row[sdk])]));
process.stdout.write(JSON.stringify(installation));
