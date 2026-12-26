// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/fumadocs/layouts/notebook/sidebar.tsx
// Apache-2.0. Span changes: Reuse exact SidebarViewport JSX and sidebar item/separator/content Tailwind classes; replace Fumadocs provider wrappers with standard DOM elements for Vite.
import type {ComponentProps} from "react";
import {cn} from "../../utils/cn";

export function SidebarViewport({children, className, ...props}: ComponentProps<"div">) {
  return (
    <div
      data-docs-sidebar-viewport=""
      className={cn(
        "min-h-0 flex-1 overflow-y-auto overscroll-contain",
        "mask-[linear-gradient(to_bottom,transparent,white_8px,white_calc(100%-56px),transparent)]",
        className,
      )}
      {...props}
    >
      <div className="flex w-full flex-col gap-0.5 pt-1 pb-14">{children}</div>
    </div>
  );
}


export function SidebarContent({children,className,...props}: ComponentProps<"aside">) {
  return <div data-sidebar-placeholder="" className="sticky top-(--fd-docs-row-1) z-20 h-[calc(var(--fd-docs-height)-var(--fd-docs-row-1))] [grid-area:sidebar] max-md:hidden">
    <aside id="nd-sidebar" className={cn("absolute inset-0 flex w-(--fd-sidebar-width) flex-col gap-4 px-3 pt-5 text-sm",className)} {...props}>{children}</aside>
  </div>;
}
export function SidebarSeparator({children,className,...props}: ComponentProps<"p">) {
  return <p data-sidebar-section="" className={cn("flex h-7 items-center gap-2 px-2 text-[13px] leading-[18px] font-medium text-(--docs-fg-subtle) [&_svg]:size-3.5 [&_svg]:shrink-0","[&:not(:first-child)]:mt-2",className)} {...props}>{children}</p>;
}
export function SidebarItem({children,className,...props}: ComponentProps<"a">) {
  return <a className={cn("relative flex min-h-7 w-full flex-row items-center gap-2 rounded-lg px-2 py-[5px] text-start text-[13px] leading-[18px] font-medium text-(--docs-fg) [&_svg]:size-3.5 [&_svg]:shrink-0","hover:bg-(--docs-item-hover) data-[active=true]:bg-(--docs-item-active) data-[active=true]:text-foreground",className)} {...props}>{children}</a>;
}
