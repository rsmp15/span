// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/sheet/basic.tsx
// Span retains the real React demo; removes external/brand assets and changes sample branding/links where applicable.
"use client";
import {Button, Sheet} from "@heroui/react";

export function Basic() {
  return (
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
                <Button variant="secondary">Cancel</Button>
              </Sheet.Close>
              <Sheet.Close>
                <Button variant="secondary">Confirm</Button>
              </Sheet.Close>
            </Sheet.Footer>
          </Sheet.Dialog>
        </Sheet.Content>
      </Sheet.Backdrop>
    </Sheet>
  );
}
