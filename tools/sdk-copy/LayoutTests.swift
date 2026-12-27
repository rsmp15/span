import SwiftUI
import UIKit
import XCTest
import SpanCopies

final class LayoutTests: XCTestCase {
    @MainActor
    private func check<Content: View>(_ view: Content) throws {
        let host = UIHostingController(rootView: view)
        let viewport = CGSize(width: 393, height: 852)
        host.loadViewIfNeeded()
        host.view.frame = CGRect(origin: .zero, size: viewport)
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        let size = host.sizeThatFits(in: viewport)
        XCTAssertTrue(size.width.isFinite && size.width > 0, "Invalid width \(size.width)")
        XCTAssertTrue(size.height.isFinite && size.height > 0, "Invalid height \(size.height)")
    }

    // CASES
}
