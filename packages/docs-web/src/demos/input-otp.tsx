// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/input-otp/basic.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import {InputOTP, Label, Link} from "@heroui/react";
import {useState} from "react";

export function Basic() {
  const [resends, setResends] = useState(0);
  const [value, setValue] = useState("");
  return (
    <div className="flex w-[280px] flex-col gap-2">
      <div className="flex flex-col gap-1">
        <Label>Verify account</Label>
        <p className="text-sm text-muted">Enter any six digits to try the demo.</p>
      </div>
      <InputOTP maxLength={6} value={value} onChange={setValue} aria-label="Verification code">
        <InputOTP.Group>
          <InputOTP.Slot index={0} />
          <InputOTP.Slot index={1} />
          <InputOTP.Slot index={2} />
        </InputOTP.Group>
        <InputOTP.Separator />
        <InputOTP.Group>
          <InputOTP.Slot index={3} />
          <InputOTP.Slot index={4} />
          <InputOTP.Slot index={5} />
        </InputOTP.Group>
      </InputOTP>
      <div className="flex items-center gap-[5px] px-1 pt-1">
        <p className="text-sm text-muted">Didn&apos;t receive a code?</p>
        <Link className="text-foreground underline" href="#" onPress={() => { setValue(""); setResends((count) => count + 1); }}>
          Resend
        </Link>
      </div>
      <p role="status" className="text-sm text-muted">{value.length === 6 ? "Code complete (demo only)" : resends > 0 ? `Demo code reset ${resends} ${resends === 1 ? "time" : "times"}` : `${value.length}/6 digits entered`}</p>
    </div>
  );
}
