# Original advanced native components

These are independently designed Span Compose controls, not HeroUI Pro source or assets. They use the repository's existing Compose and Material dependencies, without new third-party libraries. The catalog has a dedicated **Advanced** filter, and gives each component a real native example.

- `SpanAutocomplete` (autocomplete / combo-box): controlled query, selection, optional custom value.
- `SpanMorphTabs`: controlled tab identity and animated spring indicator.
- `SpanNumberStepper`: bounded controlled integer value, explicit increment/decrement.
- `SpanAdaptiveProgress`: controlled determinate progress with horizontal or circular presentation; distinct from the motion donut visualization.
- `SpanDatePicker`: actual native Material 3 date picker and confirmed UTC date.
- `SpanFlipCard`: callback-driven 3D rotation, original reversible card.
- `SpanTimeline`: accessible controlled event selection.
- `SpanModelSelector`: model metadata selection; does not call AI services.
- `SpanChatAttachments`: controlled attachment metadata, removal and add callback. The catalog launches Android's document chooser for actual files. No upload/backend is implied.
- `SpanMotionCarousel`: actual horizontal pager, either parallax or layered stack mode, selected-page callback. These differ from the existing swipe-to-dismiss deck.
- `SpanSwipeActions`: controlled Save/Archive callbacks on a drag-to-reveal row, with a discoverable actions button; overlaps conceptually with swipeable-list but gives an independent reveal-and-confirm interaction.
- `SpanDraggableCard`: two-axis movement within a bounded host, normalized drop callback; distinct from sortable stack reorder.

Catalog emulator coverage asserts actual selections, changes, gestures and feedback, and captures representative screenshots. This is native functionality, not a claim of proprietary visual/animation parity.
