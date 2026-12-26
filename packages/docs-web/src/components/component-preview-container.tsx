// Adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/component-preview-container.tsx (Apache-2.0).
// Keep the actual frame, preview-stage, alignment and code-section JSX/classes. Replace server demo-control dependencies with static source-backed language tabs supplied by parent.
"use client";
import type {ReactNode} from "react";
import {cn} from "../utils/cn";
export function ComponentPreviewContainer({name,children,code,description,align="center"}:{name:string;children:ReactNode;code?:ReactNode;description?:string;align?:"center"|"end"|"start"}) {
 const alignmentClasses={center:"items-center justify-center",end:"items-end justify-end",start:"items-start justify-start"};
 return <div className="component-preview-container group relative my-6 w-full" data-name={name}>
  {!!description && <p className="mb-3 text-sm leading-5 text-(--docs-fg-muted)">{description}</p>}
  <div className="demo-frame flex flex-col rounded-[20px] bg-(--docs-demo) p-2 [--docs-code:var(--docs-demo)]">
   <div data-name={name} className={cn("preview not-prose relative flex min-h-[220px] w-full overflow-hidden rounded-[14px] bg-background","p-4 sm:p-8",alignmentClasses[align])}>
    <div className="flex w-full items-center justify-center">{children}</div>
   </div>
   {code ? <div className="code-section relative overflow-hidden rounded-b-[14px]">{code}</div>:null}
  </div>
 </div>;
}
