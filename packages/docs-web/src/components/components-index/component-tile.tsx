// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/components/components-index/component-tile.tsx
// Apache-2.0. Span changes: Remove Pro-only links/status/video branch, use plain anchors and first-party screenshots generated from actual compiled Span Flutter component previews. Original image tile/frame JSX and layout classes are retained.
"use client";

import type {CatalogItem} from "../../catalog";
import type {ReactNode} from "react";
import {DemoFrame} from "../demo-frame";

function TileLink({
  children,
  className,
  item,
}: {
  children: ReactNode;
  className?: string;
  item: CatalogItem;
}) {
  return <a className={className} href={item.href}>{children}</a>;
}

/** A component card on the components index and in Related Components. */
export function ComponentTile({item}: {item: CatalogItem}) {
  const title = (
    <span className="order-1 flex h-5 min-w-0 items-center gap-2 text-sm font-medium text-(--docs-fg) sm:order-2">
      <span className="truncate">{item.title}</span>
    </span>
  );

  return (
    <TileLink className="group flex flex-col gap-[9px] rounded-[18px]" item={item}>
      {title}
      <DemoFrame
        className="order-2 transition-opacity duration-150 group-hover:opacity-85 sm:order-1"
        size="sm"
        stageClassName="h-[300px]"
      >
        <img
          alt=""
          className="absolute inset-0 block size-full object-contain dark:hidden"
          height={594}
          loading="lazy"
          src={item.media.light}
          width={874}
        />
        <img
          alt=""
          className="absolute inset-0 hidden size-full object-contain dark:block"
          height={594}
          loading="lazy"
          src={item.media.dark}
          width={874}
        />
      </DemoFrame>
    </TileLink>
  );
}
