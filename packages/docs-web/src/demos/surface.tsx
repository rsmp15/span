// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/surface/basic.tsx
// Span retains the real React demo; removes external/brand assets and changes sample branding/links where applicable.
"use client";
import {Surface} from "@heroui/react";

export function Basic() {
  return (
    <Surface className="flex min-w-[320px] flex-col gap-3 rounded-3xl p-6" variant="default">
      <h3 className="text-base font-semibold text-foreground">Surface Content</h3>
      <p className="text-sm text-muted">
        This is a default surface variant. It uses bg-surface styling.
      </p>
    </Surface>
  );
}
