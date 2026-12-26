import XCTest
@testable import SpanUI
final class SpanMotionTests: XCTestCase {
    func testStableMotionInventory() {
        let expected:Set<String> = Set(["motion-add-to-cart","motion-agent-activity","motion-alert","motion-animated-badge","motion-approval-card","motion-avatar-group","motion-before-after","motion-bookmark-button","motion-bottom-sheet","motion-bouncy-accordion","motion-button","motion-card","motion-checkbox","motion-citations","motion-code-block","motion-color-picker","motion-confetti","motion-copy-button","motion-donut","motion-expandable-control","motion-file-diff","motion-follow-button","motion-image-generation","motion-image-viewer","motion-input","motion-keypad","motion-like-button","motion-line-chart","motion-loader","motion-loading-states","motion-lock-toggle","motion-menu","motion-message","motion-message-bubble","motion-message-scroller","motion-morphing-modal","motion-multi-select","motion-mute-toggle","motion-notification-bell","motion-number","motion-otp-input","motion-prompt-input","motion-radio","motion-range-slider","motion-select","motion-slide-button","motion-sortable-stack","motion-sparkline","motion-star-rating","motion-streaming-response","motion-swipe-deck","motion-swipeable-list","motion-switch","motion-tabs","motion-text-animation","motion-toast","motion-todo-list","motion-tool-approval","motion-tool-result","motion-upvote-button","motion-voice-orb","motion-wheel-picker"])
        XCTAssertEqual(Set(SpanMotionComponent.allCases.map(\.rawValue)),expected)
        XCTAssertEqual(SpanMotionComponent.allCases.count,62)
        XCTAssertEqual(SpanComponent.allCases.count,44)
        XCTAssertTrue(Set(SpanComponent.allCases.map(\.rawValue)).isDisjoint(with:expected))
    }
}
