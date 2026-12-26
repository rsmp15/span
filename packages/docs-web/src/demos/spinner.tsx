// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/spinner/basic.tsx
// Span retains the real React demo; removes external/brand assets and changes sample branding/links where applicable.
"use client";
import type {SpinnerProps} from "@heroui/react";

import {Spinner} from "@heroui/react";

export function SpinnerBasic(props: SpinnerProps) {
  return (
    <div className="flex items-center gap-4">
      <Spinner {...props} />
    </div>
  );
}
