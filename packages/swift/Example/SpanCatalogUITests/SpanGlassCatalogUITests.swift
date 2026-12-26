import XCTest

final class SpanGlassCatalogUITests: XCTestCase {
    private let ids = ["glass-button", "glass-toolbar", "glass-tab-bar", "glass-navigation-bar",
                       "glass-morphing-controls", "glass-sheet", "glass-search-bar", "glass-segmented-control",
                       "glass-slider", "glass-switch", "glass-menu", "glass-card"]

    override func setUpWithError() throws { continueAfterFailure = false }

    private func open(_ id: String, _ app: XCUIApplication) {
        let search = app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8), app.debugDescription)
        let clear = app.buttons["Clear search"]
        if clear.exists { clear.tap() }
        search.tap()
        search.typeText(id)
        let row = app.buttons["catalog-" + id]
        XCTAssertTrue(row.waitForExistence(timeout: 8), id)
        if !row.isHittable { app.swipeUp() }
        row.tap()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout: 8), id)
        let renderer = app.staticTexts["glass-renderer"]
        XCTAssertTrue(renderer.waitForExistence(timeout: 5), id)
        if #available(iOS 26.0, *) {
            XCTAssertEqual(renderer.label, "Native system Liquid Glass", "Modern runtime must actually use the native SDK")
        } else {
            XCTAssertEqual(renderer.label, "Standard controls and Material fallback")
        }
    }

    private func back(_ id: String, _ app: XCUIApplication) {
        let back = app.navigationBars[id].buttons.firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 5), app.debugDescription)
        back.tap()
        XCTAssertTrue(app.navigationBars["Components"].waitForExistence(timeout: 8), app.debugDescription)
    }

    private func button(_ label: String, _ app: XCUIApplication) -> XCUIElement {
        let control = app.buttons[label]
        XCTAssertTrue(control.waitForExistence(timeout: 5), app.debugDescription)
        if !control.isHittable { app.swipeUp() }
        XCTAssertTrue(control.isHittable, app.debugDescription)
        return control
    }

    private func expectCount(_ expected: Int, _ app: XCUIApplication) {
        let count = app.staticTexts["interaction-count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        XCTAssertEqual(count.label, "Interaction count: " + String(expected))
    }

    func testAllGlassScreensAndScreenshots() {
        let app = XCUIApplication()
        app.launch()
        for id in ids {
            open(id, app)
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "Span-" + id
            screenshot.lifetime = .keepAlways
            add(screenshot)
            back(id, app)
        }
    }

    func testNativeGlassActionViews() {
        let app = XCUIApplication()
        app.launch()
        open("glass-button", app)
        button("Regular glass action", app).tap()
        button("Prominent glass action", app).tap()
        XCTAssertFalse(app.buttons["Disabled glass action"].isEnabled)
        expectCount(2, app)
        back("glass-button", app)

        open("glass-toolbar", app)
        button("Add action", app).tap()
        expectCount(1, app)
        back("glass-toolbar", app)

        open("glass-morphing-controls", app)
        button("Expand glass controls", app).tap()
        XCTAssertEqual(app.staticTexts["glass-morph-state"].label, "Expanded")
        button("Secondary glass action", app).tap()
        expectCount(1, app)
        button("Collapse glass controls", app).tap()
        XCTAssertFalse(app.buttons["Secondary glass action"].exists)
        back("glass-morphing-controls", app)

        open("glass-sheet", app)
        button("Open native sheet", app).tap()
        XCTAssertTrue(app.staticTexts["Native glass sheet"].waitForExistence(timeout: 8))
        button("Done", app).tap()
        expectCount(1, app)
        back("glass-sheet", app)

        open("glass-menu", app)
        button("Open glass menu", app).tap()
        button("Save", app).tap()
        expectCount(1, app)
        back("glass-menu", app)

        open("glass-card", app)
        button("Explore", app).tap()
        expectCount(1, app)
    }

    func testNativeSystemNavigationControls() {
        let app = XCUIApplication()
        app.launch()
        open("glass-tab-bar", app)
        let saved = app.tabBars.buttons["Saved"]
        XCTAssertTrue(saved.waitForExistence(timeout: 8), app.debugDescription)
        if !saved.isHittable { app.swipeUp() }
        saved.tap()
        XCTAssertEqual(app.staticTexts["glass-tab-selection"].label, "Selected: Saved")
        back("glass-tab-bar", app)

        open("glass-navigation-bar", app)
        button("Add navigation", app).tap()
        expectCount(1, app)
        button("Open details", app).tap()
        XCTAssertTrue(app.staticTexts["Navigation details"].waitForExistence(timeout: 5), app.debugDescription)
        app.navigationBars["Details"].buttons.firstMatch.tap()
        back("glass-navigation-bar", app)

        open("glass-search-bar", app)
        var search = app.searchFields["Find a place"]
        if !search.exists {
            let searchAction = app.buttons["Search"]
            if searchAction.exists { searchAction.tap() }
            search = app.searchFields.firstMatch
        }
        XCTAssertTrue(search.waitForExistence(timeout: 8), app.debugDescription)
        if !search.isHittable { app.swipeDown() }
        search.tap()
        search.typeText("Ocean")
        XCTAssertTrue(app.staticTexts["Ocean"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Forest"].exists)
        // Native iOS 26 bottom search temporarily hides the navigation bar
        // while editing. The verified hierarchy exposes a system close action;
        // dismiss search as a real user before exercising the actual back button.
        if !app.navigationBars["glass-search-bar"].exists {
            let close = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "close")).firstMatch
            let cancel = app.buttons["Cancel"]
            let dismissSearch = close.exists ? close : cancel
            XCTAssertTrue(dismissSearch.waitForExistence(timeout: 5), app.debugDescription)
            dismissSearch.tap()
            XCTAssertTrue(app.navigationBars["glass-search-bar"].waitForExistence(timeout: 8), app.debugDescription)
        }
        back("glass-search-bar", app)

        open("glass-segmented-control", app)
        button("Week", app).tap()
        XCTAssertEqual(app.staticTexts["glass-segment-selection"].label, "Selected: Week")
        back("glass-segmented-control", app)

        open("glass-slider", app)
        let slider = app.sliders.firstMatch
        XCTAssertTrue(slider.waitForExistence(timeout: 5), app.debugDescription)
        slider.adjust(toNormalizedSliderPosition: 0.8)
        XCTAssertNotEqual(app.staticTexts["glass-slider-value"].label, "Level: 35")
        back("glass-slider", app)

        open("glass-switch", app)
        let toggle = app.switches["Glass notifications"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), app.debugDescription)
        toggle.tap()
        XCTAssertEqual(app.staticTexts["glass-switch-value"].label, "On")
    }
}
