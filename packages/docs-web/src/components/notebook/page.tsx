// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/fumadocs/layouts/notebook/page/index.tsx
// Apache-2.0. Span changes: Keep exact article/title/description/TOC layout and scroll spy; replace Next/Fumadocs breadcrumb/provider/translation dependencies with local anchors and mobile details.
import type {ComponentProps,ReactNode} from "react";
import {cn} from "../../utils/cn";
import {ActiveHeadingProvider} from "./active-heading";
import {TOCItems, type TOCItemType} from "./toc-items";
export function DocsPage({children,toc,component}: {children:ReactNode;toc:TOCItemType[];component?:string}) {
  return <ActiveHeadingProvider toc={toc}>
    <details data-toc-popover="" className="sticky top-[56px] z-10 [grid-area:toc-popover] xl:hidden">
      <summary className="cursor-pointer px-5 py-2 text-sm text-(--docs-fg-muted)">On this page</summary>
      <div data-toc-popover-content="" className="flex max-h-[50vh] flex-col overflow-y-auto px-4 md:px-6"><TOCItems items={toc}/></div>
    </details>
    <article id="nd-page" className="flex min-w-0 flex-col gap-4 px-5 pt-8 pb-16 [grid-area:main] md:px-8 md:pt-4 xl:pt-22">
      {component ? <div className="flex items-center gap-2 text-[13px] text-(--docs-fg-muted)"><a href="./">Components</a><span>›</span><span>{component}</span></div>:null}
      {children}
    </article>
    <div className="sticky top-(--fd-docs-row-3) flex h-[calc(var(--fd-docs-height)-var(--fd-docs-row-3))] w-(--fd-toc-width) flex-col gap-1 ps-4 pe-5 pt-[96px] pb-2 [grid-area:toc] max-xl:hidden" id="nd-toc">
      <h3 className="text-[13px] leading-[18px] font-medium text-(--docs-fg-subtle)" id="toc-title">On this page</h3>
      <div className="overflow-y-auto min-h-0"><TOCItems items={toc}/></div>
    </div>
  </ActiveHeadingProvider>;
}
/**
 * Add typography styles
 */
export function DocsBody({children, className, ...props}: ComponentProps<"div">) {
  return (
    <div {...props} className={cn("prose flex-1", className)}>
      {children}
    </div>
  );
}

export function DocsDescription({children, className, ...props}: ComponentProps<"p">) {
  // Don't render if no description provided
  if (children === undefined) return null;

  return (
    <p
      {...props}
      className={cn("max-w-[560px] text-base leading-6 text-(--docs-fg-muted)", className)}
    >
      {children}
    </p>
  );
}

export function DocsTitle({children, className, ...props}: ComponentProps<"h1">) {
  return (
    <h1
      {...props}
      className={cn(
        "text-[30px] leading-9 font-semibold tracking-[-0.022em] text-foreground",
        className,
      )}
    >
      {children}
    </h1>
  );
}

