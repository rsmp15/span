// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/close-button/default.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import {Button, CloseButton} from "@heroui/react";
import {useState} from "react";

export function Default() {
  const [dismissed, setDismissed] = useState(false);
  return (
    <div className="flex flex-col items-center gap-3">
      {!dismissed ? (
        <div className="flex items-center gap-4 rounded-xl bg-default p-3">
          <span className="text-sm">Dismissible message</span>
          <CloseButton aria-label="Dismiss message" onPress={() => setDismissed(true)} />
        </div>
      ) : <Button size="sm" variant="secondary" onPress={() => setDismissed(false)}>Restore message</Button>}
      <p role="status" className="text-sm text-muted">{dismissed ? "Message dismissed" : "Message visible"}</p>
    </div>
  );
}
