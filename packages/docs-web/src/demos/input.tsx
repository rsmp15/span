// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input/basic.tsx
// Span retains the real React demo; removes external/brand assets and changes sample branding/links where applicable.
"use client";
import type {InputProps} from "@heroui/react";

import {Input} from "@heroui/react";

export function Basic(props: InputProps) {
  return <Input {...props} aria-label="Name" className="w-64" placeholder="Enter your name" />;
}
