# Native source-derived toast motion

Pinned Apache-2.0 HeroUI Native commit 13a45304e1996711ab0dc15f700d24d2027a5b6a toast animation sources. Native Overlay shelves keyed by root and placement; latest 3, front semantics and touch only, 10dp/0.97 cover stack over 300ms, cover fade 150ms, height spring K1200/D100/M3. Actual entry ±100dp spring M3 K900 D120, exit 150ms cubic(.4,0,1,1) with .97 scale and .5 opacity. Actual vertical outward swipe >50dp or velocity >500, opposite rubber 40dp, timer pause/resume on contact. Release decay uses Flutter's native FrictionSimulation as an approximation, not measured frame parity. Reduced motion preserves interaction and skips dynamic motion. Existing SpanToast.show and idempotent hide callback retained.

Native recording fixture and real state assertions cover entry, two-toast stack, reveal previous, bottom entry, outward dismissal. No recorded parity claim absent paired native captures.
