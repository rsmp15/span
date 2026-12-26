
import XCTest
@testable import SpanUI

final class SpanGlassTests: XCTestCase {
    func testStableGlassCatalogIDs() {
        let expected = Set(["glass-button", "glass-toolbar", "glass-tab-bar", "glass-navigation-bar",
                            "glass-morphing-controls", "glass-sheet", "glass-search-bar",
                            "glass-segmented-control", "glass-slider", "glass-switch", "glass-menu", "glass-card"])
        XCTAssertEqual(Set(SpanGlassComponent.allCases.map(\.id)), expected)
        XCTAssertEqual(SpanGlassComponent.allCases.count, 12)
    }
    func testRuntimeLabelReflectsNativeSDKAvailability() {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            XCTAssertTrue(SpanGlassRuntime.hasNativeEffect)
            XCTAssertEqual(SpanGlassRuntime.rendererLabel, "Native system Liquid Glass")
            return
        }
        #endif
        XCTAssertFalse(SpanGlassRuntime.hasNativeEffect)
        XCTAssertEqual(SpanGlassRuntime.rendererLabel, "Standard controls and Material fallback")
    }
}
