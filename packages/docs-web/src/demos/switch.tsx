// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/switch/basic.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import type {SwitchProps} from "@heroui/react";

import {Switch} from "@heroui/react";
import {useState} from "react";

export function Basic(props: SwitchProps) {
  const [selected, setSelected] = useState(false);
  return (
    <div className="flex flex-col items-center gap-3">
    <Switch {...props} isSelected={selected} onChange={(value) => { setSelected(value); props.onChange?.(value); }}>
      <Switch.Content>
        <Switch.Control>
          <Switch.Thumb />
        </Switch.Control>
        Enable notifications
      </Switch.Content>
    </Switch>
    <p role="status" className="text-sm text-muted">Notifications {selected ? "on" : "off"}</p>
    </div>
  );
}
