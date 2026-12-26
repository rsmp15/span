// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/button/basic.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import type {ButtonProps} from "@heroui/react";

import {Button} from "@heroui/react";
import {useState} from "react";

export function Basic(props: ButtonProps) {
  const [presses, setPresses] = useState(0);
  return (
    <div className="flex flex-col items-center gap-3">
      <Button {...props} onPress={(event) => {
        setPresses((count) => count + 1);
        props.onPress?.(event);
      }}>
        Click me
      </Button>
      <p role="status" className="text-sm text-muted">Pressed {presses} {presses === 1 ? "time" : "times"}</p>
    </div>
  );
}
