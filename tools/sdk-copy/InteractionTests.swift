import XCTest

final class CopyInteractionTests: XCTestCase {
    func test_ACTION() {
        let app = XCUIApplication()
        app.launch()
        let status = app.staticTexts["STATUS"]
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertEqual(status.label, "BEFORE")
        let control = app.buttons["BUTTON"]
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        control.tap()
        expectation(for: NSPredicate(format: "label == %@", "AFTER"), evaluatedWith: status)
        waitForExpectations(timeout: 5)
    }
}
