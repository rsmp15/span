// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/link/basic.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import {Link} from "@heroui/react";
import {useState} from "react";

export function LinkBasic() {
  const [followed, setFollowed] = useState(false);
  return (
    <div className="flex flex-col items-center gap-3">
      <Link href="#" onPress={() => setFollowed(true)}>
        Call to action
        <Link.Icon />
      </Link>
      <p role="status" className="text-sm text-muted">{followed ? "Link activated" : "Follow the example link"}</p>
    </div>
  );
}
