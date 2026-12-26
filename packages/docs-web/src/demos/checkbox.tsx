// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/checkbox/basic.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import type {CheckboxProps} from "@heroui/react";

import {Checkbox} from "@heroui/react";
import {useState} from "react";

export function Basic(props: CheckboxProps) {
  const [accepted, setAccepted] = useState(false);
  return (
    <div className="flex flex-col items-center gap-3">
    <Checkbox {...props} name="basic-terms" isSelected={accepted} onChange={(value) => { setAccepted(value); props.onChange?.(value); }}>
      <Checkbox.Content>
        <Checkbox.Control>
          <Checkbox.Indicator />
        </Checkbox.Control>
        Accept terms and conditions
      </Checkbox.Content>
    </Checkbox>
    <p role="status" className="text-sm text-muted">Terms {accepted ? "accepted" : "not accepted"}</p>
    </div>
  );
}
