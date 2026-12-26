// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/sheet/basic.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import {Button, Sheet} from "@heroui/react";
import {useState} from "react";

export function Basic() {
  const [result, setResult] = useState("");
  return (
    <div className="flex flex-col items-center gap-3">
    <Sheet>
      <Sheet.Trigger>
        <Button variant="secondary">Open Sheet</Button>
      </Sheet.Trigger>
      <Sheet.Backdrop>
        <Sheet.Content className="mx-auto max-h-[95vh] max-w-[420px]">
          <Sheet.Dialog>
            <Sheet.Handle />
            <Sheet.CloseTrigger />
            <Sheet.Header>
              <Sheet.Heading>Sheet Title</Sheet.Heading>
            </Sheet.Header>
            <Sheet.Body>
              <p className="text-sm text-muted">
                This is a bottom sheet built with smooth drag-to-dismiss animations. Try dragging
                the handle down to close, or use the close button.
              </p>
            </Sheet.Body>
            <Sheet.Footer>
              <Sheet.Close>
                <Button variant="secondary" onPress={() => setResult("Sheet cancelled")}>Cancel</Button>
              </Sheet.Close>
              <Sheet.Close>
                <Button variant="secondary" onPress={() => setResult("Sheet confirmed")}>Confirm</Button>
              </Sheet.Close>
            </Sheet.Footer>
          </Sheet.Dialog>
        </Sheet.Content>
      </Sheet.Backdrop>
    </Sheet>
    <p role="status" className="text-sm text-muted">{result || "Open the sheet to choose an action"}</p>
    </div>
  );
}
