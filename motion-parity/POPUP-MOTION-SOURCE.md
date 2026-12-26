# Pinned HeroUI popup, radio and toast motion source targets

Reference: public Apache-2.0 HeroUI Native exact `13a45304e1996711ab0dc15f700d24d2027a5b6a`.
This is a source audit, **not measured native frame parity**. Keep the normal,
dismiss, cancelled-drag and disabled-animation variants separate; verify the
actual portal/sheet lifecycle and accessibility state.

| Behavior | Default source configuration |
|---|---|
| Popover / Select popover / Menu content | Shared driven enter starts only after position measured. 200ms Easing.out(Easing.ease), opacity0→1, scale .97→1, translate signed offset `min(offset,12dp)` toward final position. Top/left start positive toward the trigger, bottom/right negative. Exit150ms out(ease), translates from0 back toward trigger by same clamped distance, opacity1→0, no inferred exit scale. |
| Dialog / Select dialog content | Enter200ms out(ease), scale.96→1 + opacity0→1. Exit150ms in(ease), scale1→.96 + opacity1→0. Downward gesture drives progress 1→2 from measured screen and panel top, scale1→.95; upward rubber move capped−50dp. Release beyond progress1.1 dismisses via K900 D120 M4 spring then actual close callback300ms; short drags spring back to stable open state. Distinguish touch-cancel from dismiss. |
| Shared overlay | Default opacity triplet [0,1,0] mapped to popup progress0,1,2, backdrop theme color separately; use actual overlay hit testing and portal state. |
| Menu item | Press scale .98, timing150ms; background color press/touch release150ms; submenu item intentionally does not scale. Disabled animation snaps background and scale1. |
| Radio thumb | Default indicator scale1.5→1 with 300ms Easing.out(Easing.ease), disabled animation snaps to1. Root/field state association separate from indicator visuals; do not duplicate group accessibility targets. |
| Toast | Top/bottom enter via springified vertical fade-entry starting opacity1 and translate ±100dp, explicitly mass3 (other defaults from pinned Reanimated implementation, not guessed). Exit150ms cubic(.4,0,1,1), translate ±100, opacity1→.5, scale1→.97. Stack relative y shifts 10dp and scale .97 behind front, timing300ms; stack height follows front via K1200 D100 M3; cover fade150ms, drag scale .995. Actual dismiss/stack/reveal state independent of decorative frames. |

Source files:
- `src/helpers/internal/hooks/use-popup-{popover-content,dialog-content,overlay}-animation.ts`
- `src/components/menu/menu.animation.ts`
- `src/components/radio/radio.animation.ts`, `src/components/radio/radio.tsx`
- `src/components/toast/toast.animation.ts`

Capture plan: open and dismiss popup with same trigger/placement/option and no fake overlay;
for dialog record tap open, explicit close, short swipe return, long swipe dismiss; toast
record one insert/dismiss and real stack insertion; radio select a different target and
record indicator, dot color and actual selected/open/dismissed state.
