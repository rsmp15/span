import XCTest

final class SpanCatalogUITests: XCTestCase {
    private let ids = ["accordion","alert","avatar","bottom-sheet","button","card","checkbox","chip","close-button","control-field","description","dialog","field-error","glass-view","input","input-group","input-otp","label","link-button","list-group","menu","popover","portal","pressable-feedback","radio","radio-group","scroll-shadow","search-field","select","separator","skeleton","skeleton-group","slider","spinner","sub-menu","surface","switch","tabs","tag-group","text","text-area","text-field","theme-background","toast"]

    override func setUpWithError() throws { continueAfterFailure = false }

    private func open(_ id: String, _ app: XCUIApplication) {
        let search = app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        search.tap()
        if let old = search.value as? String, !old.isEmpty, old != "Search" { search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue,count:old.count)) }
        search.typeText(id)
        let row = app.buttons["catalog-" + id]
        XCTAssertTrue(row.waitForExistence(timeout:8),id)
        row.coordinate(withNormalizedOffset: CGVector(dx:0.15,dy:0.5)).tap()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout:8),app.debugDescription)
        XCTAssertTrue(app.staticTexts["interaction-count"].waitForExistence(timeout:5),id)
    }

    func testAllCatalogEntriesAndScreenshots() {
        let app = XCUIApplication()
        app.launch()
        for id in ids {
            open(id, app)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "Span-" + id
            attachment.lifetime = .keepAlways
            add(attachment)
            app.navigationBars.firstMatch.buttons.firstMatch.tap()
            XCTAssertTrue(app.navigationBars["Components"].waitForExistence(timeout:5))
        }
    }

    func testButtonAndAccordionInteraction() {
        let app = XCUIApplication()
        app.launch()
        open("button", app)
        let active = app.buttons["sm"]
        XCTAssertTrue(active.waitForExistence(timeout:5))
        active.tap()
        let count = app.staticTexts["interaction-count"]
        if !count.isHittable { app.swipeUp() }
        XCTAssertTrue(count.waitForExistence(timeout:5))
        XCTAssertTrue(count.label.contains("1"))
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        open("accordion",app)
        let disclosure = app.buttons["What is Span?"]
        XCTAssertTrue(disclosure.waitForExistence(timeout:5))
        disclosure.tap()
        XCTAssertTrue(app.staticTexts["A cross-platform component system with native implementations."].waitForExistence(timeout:5))
    }
}
