# Span Motion (Flutter)

Native Flutter adaptation of the 62 public component directories in starc007/beui-native, pinned at 2398ef944a08417486b57e2882cb7d887a8b1c3e. The upstream shared surface.tsx primitive is not counted as a separate family. MIT notice retained in MOTION-LICENSE (Copyright (c) 2026 beUI and Saurabh). No Pro assets or source, and no webview or React Native runtime.

```dart
import 'package:span/span.dart';

SpanMotionAddToCart(onChanged: (state) => debugPrint(state));
SpanMotionFamily(family: 'swipe-deck', onChanged: (value) => debugPrint(value));
SpanMotionBeforeAfter(before: before, after: after, position: position, onChanged: setPosition);
SpanMotionChart(values: [2, 4, 3, 9], kind: 'line-chart');
```

All existing 44 core gallery entries are retained. Motion variants use separate motion- IDs. Each family has a distinct interactive native implementation and a gallery example. Named adapters share reusable Flutter primitives for presses, rolling numbers, charts, split reveal and animation stages, and the common onChanged semantic state callback. This is an initial behavioral adaptation, NOT API-compatible with React Native or a frame-for-frame port: advanced animations (individual icon glyph path drawing, spring physics, haptics, glass effects, data streaming, image transition choreography, full compound APIs, chart interpolation and every configuration) are simplified. Image panels use caller-provided widgets or original illustrative placeholders rather than copying licensed imagery. Flutter-native loader painter exposes all 17 named loader treatments; five text treatments and an OTP slot animation are included as reusable widgets. These are native approximations rather than original timing curves. The demo state is internal and finite, not connected to external agents or tools. Widget tests activate every family and verify state changes; mobile integration reuses gallery navigation tests. Test results depend on the GitHub Actions run.

## Inventory

- `motion-add-to-cart` — `SpanMotionAddToCart`
- `motion-agent-activity` — `SpanMotionAgentActivity`
- `motion-alert` — `SpanMotionAlert`
- `motion-animated-badge` — `SpanMotionAnimatedBadge`
- `motion-approval-card` — `SpanMotionApprovalCard`
- `motion-avatar-group` — `SpanMotionAvatarGroup`
- `motion-before-after` — `SpanMotionBeforeAfter`
- `motion-bookmark-button` — `SpanMotionBookmarkButton`
- `motion-bottom-sheet` — `SpanMotionBottomSheet`
- `motion-bouncy-accordion` — `SpanMotionBouncyAccordion`
- `motion-button` — `SpanMotionButton`
- `motion-card` — `SpanMotionCard`
- `motion-checkbox` — `SpanMotionCheckbox`
- `motion-citations` — `SpanMotionCitations`
- `motion-code-block` — `SpanMotionCodeBlock`
- `motion-color-picker` — `SpanMotionColorPicker`
- `motion-confetti` — `SpanMotionConfetti`
- `motion-copy-button` — `SpanMotionCopyButton`
- `motion-donut` — `SpanMotionDonut`
- `motion-expandable-control` — `SpanMotionExpandableControl`
- `motion-file-diff` — `SpanMotionFileDiff`
- `motion-follow-button` — `SpanMotionFollowButton`
- `motion-image-generation` — `SpanMotionImageGeneration`
- `motion-image-viewer` — `SpanMotionImageViewer`
- `motion-input` — `SpanMotionInput`
- `motion-keypad` — `SpanMotionKeypad`
- `motion-like-button` — `SpanMotionLikeButton`
- `motion-line-chart` — `SpanMotionLineChart`
- `motion-loader` — `SpanMotionLoader`
- `motion-loading-states` — `SpanMotionLoadingStates`
- `motion-lock-toggle` — `SpanMotionLockToggle`
- `motion-menu` — `SpanMotionMenu`
- `motion-message` — `SpanMotionMessage`
- `motion-message-bubble` — `SpanMotionMessageBubble`
- `motion-message-scroller` — `SpanMotionMessageScroller`
- `motion-morphing-modal` — `SpanMotionMorphingModal`
- `motion-multi-select` — `SpanMotionMultiSelect`
- `motion-mute-toggle` — `SpanMotionMuteToggle`
- `motion-notification-bell` — `SpanMotionNotificationBell`
- `motion-number` — `SpanMotionNumber`
- `motion-otp-input` — `SpanMotionOtpInput`
- `motion-prompt-input` — `SpanMotionPromptInput`
- `motion-radio` — `SpanMotionRadio`
- `motion-range-slider` — `SpanMotionRangeSlider`
- `motion-select` — `SpanMotionSelect`
- `motion-slide-button` — `SpanMotionSlideButton`
- `motion-sortable-stack` — `SpanMotionSortableStack`
- `motion-sparkline` — `SpanMotionSparkline`
- `motion-star-rating` — `SpanMotionStarRating`
- `motion-streaming-response` — `SpanMotionStreamingResponse`
- `motion-swipe-deck` — `SpanMotionSwipeDeck`
- `motion-swipeable-list` — `SpanMotionSwipeableList`
- `motion-switch` — `SpanMotionSwitch`
- `motion-tabs` — `SpanMotionTabs`
- `motion-text-animation` — `SpanMotionTextAnimation`
- `motion-toast` — `SpanMotionToast`
- `motion-todo-list` — `SpanMotionTodoList`
- `motion-tool-approval` — `SpanMotionToolApproval`
- `motion-tool-result` — `SpanMotionToolResult`
- `motion-upvote-button` — `SpanMotionUpvoteButton`
- `motion-voice-orb` — `SpanMotionVoiceOrb`
- `motion-wheel-picker` — `SpanMotionWheelPicker`
