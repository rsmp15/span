// Upstream Apache-2.0 source: https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/demos/en/card/default.tsx
// Span retains the upstream React demo and adds observable local interactive feedback; no external effects or backend requests.
"use client";
import {CircleDollar} from "@gravity-ui/icons";
import {Card, Link} from "@heroui/react";
import {useState} from "react";

export function Default() {
  const [opened, setOpened] = useState(false);
  return (
    <Card className="w-[400px]">
      <CircleDollar aria-label="Dollar sign icon" className="text-primary size-6" role="img" />
      <Card.Header>
        <Card.Title>Become an Acme Creator!</Card.Title>
        <Card.Description>
          Visit the Acme Creator Hub to sign up today and start earning credits from your fans and
          followers.
        </Card.Description>
      </Card.Header>
      <Card.Footer>
        <Link
          aria-label="Open Creator Hub demo"
          className="text-sm"
          href="#"
          onPress={() => setOpened(true)}
        >
          Creator Hub
          <Link.Icon aria-hidden="true" />
        </Link>
      </Card.Footer>
      {opened && <p role="status" className="text-sm text-muted">Creator Hub demo opened</p>}
    </Card>
  );
}
