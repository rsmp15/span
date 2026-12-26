// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/scroll-shadow/default.tsx
// Span retains the real React demo; removes external/brand assets and changes sample branding/links where applicable.
"use client";
import {ScrollShadow} from "@heroui/react";

export default function Default() {
  return (
    <div className="w-full p-0 sm:max-w-sm">
      <ScrollShadow className="max-h-[240px] p-4">
        <div className="space-y-4">
          {Array.from({length: 10}).map((_, idx) => (
            <p key={`scroll-shadow-lorem-content-${idx}`}>
              Lorem ipsum dolor sit amet, consectetur adipiscing elit. Nullam pulvinar risus non
              risus hendrerit venenatis. Pellentesque sit amet hendrerit risus, sed porttitor quam.
              Morbi accumsan cursus enim, sed ultricies sapien.
            </p>
          ))}
        </div>
      </ScrollShadow>
    </div>
  );
}
