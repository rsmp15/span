// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/components-index/index.tsx
// Apache-2.0. Span changes: Remove Next MDX platform parser and async server catalog retrieval; retain exact getComponentsIndexToc logic and use local static catalog.
import type {ComponentsCatalog} from "../../catalog";
import {catalog} from "../../catalog";
import {ComponentsIndexView} from "./components-index-view";

/** One TOC entry per category section. */
export function getComponentsIndexToc(catalog: ComponentsCatalog): {depth:number; title:string; url:string}[] {
  return catalog.categories.map((category) => ({
    depth: 2,
    title: category.title,
    url: `#${category.id}`,
  }));
}

/** Span components rendered as the catalog index. */
export function ComponentsIndex() {
  return <ComponentsIndexView catalog={catalog} />;
}
