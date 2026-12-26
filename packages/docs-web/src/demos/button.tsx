// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/button/basic.tsx
// Span retains the real React demo; removes external/brand assets and changes sample branding/links where applicable.
"use client";
import type {ButtonProps} from "@heroui/react";

import {Button} from "@heroui/react";

export function Basic(props: ButtonProps) {
  return (
    <Button {...props} onPress={() => console.log("Button pressed")}>
      Click me
    </Button>
  );
}
