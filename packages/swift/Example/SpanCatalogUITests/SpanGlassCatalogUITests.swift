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

    private func recordGlassInteraction(_ id: String, app: XCUIApplication,
                                      target: XCUIElement, description: String,
                                      before: String, after: [String],
                                      state: () -> String, gesture: () -> Void) throws {
        XCTAssertTrue(target.exists, app.debugDescription)
        if !target.isHittable { app.swipeUp() }
        XCTAssertTrue(target.isHittable, app.debugDescription)
        let actualBefore = state()
        XCTAssertEqual(actualBefore, before, id)
        // A fresh token isolates each launch and prevents stale-marker acceptance.
        let token = UUID().uuidString
        let root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        func rect(_ value: CGRect) -> [String: Double] {
            ["x": Double(value.minX), "y": Double(value.minY), "width": Double(value.width), "height": Double(value.height)]
        }
        func publish(_ name: String, _ payload: [String: Any]) throws {
            try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
                .write(to: root.appendingPathComponent(name), options: .atomic)
        }
        func wait(_ phase: String, timeout: Double = 140) throws {
            let end = Date().addingTimeInterval(timeout)
            while Date() < end {
                if let data = try? Data(contentsOf: root.appendingPathComponent("span-glass-capture-command.json")),
                   let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   value["token"] as? String == token {
                    if value["phase"] as? String == phase { return }
                    if value["phase"] as? String == "failed" {
                        XCTFail("Host capture failed: " + id)
                        throw NSError(domain: "SpanGlassNativeCapture", code: 1)
                    }
                }
                Thread.sleep(forTimeInterval: 0.08)
            }
            XCTFail("Host capture acknowledgement timed out: " + id + " " + phase)
            throw NSError(domain: "SpanGlassNativeCapture", code: 2)
        }
        try publish("span-glass-capture-ready.json", [
            "id": id, "token": token, "interaction": description,
            "expectedBefore": before, "expectedAfterAny": after,
            "appFrame": rect(app.frame), "targetFrame": rect(target.frame),
            "renderer": app.staticTexts["glass-renderer"].label,
            "themeProbeToken": app.launchEnvironment["SPAN_CAPTURE_THEME_TOKEN"] ?? ""
        ])
        try wait("perform")
        let epoch = Date().timeIntervalSince1970
        gesture()
        // Genuine native animation settling; no intermediate values fabricated.
        Thread.sleep(forTimeInterval: id == "glass-morphing-controls" ? 2.5 : 0.65)
        let actualAfter = state()
        XCTAssertTrue(after.contains(actualAfter), id + ": " + actualAfter)
        try publish("span-glass-capture-done.json", [
            "id": id, "token": token, "actualBefore": actualBefore,
            "actualAfter": actualAfter, "gestureInvokedEpoch": epoch
        ])
        try wait("finished")
        print("SPAN_GLASS_CAPTURE_DONE|" + id)
    }

    private func glassCaptureLabel(_ identifier: String, _ app: XCUIApplication) -> String {
        let control=app.staticTexts[identifier]
        XCTAssertTrue(control.waitForExistence(timeout:5),app.debugDescription)
        return control.label
    }
    func testRecordGlassNativeFamilies() throws {
        guard ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1" else {
            throw XCTSkip("Explicit native host recording is required")
        }
        let requested = (ProcessInfo.processInfo.environment["SPAN_RECORD_GLASS_COMPONENTS"] ?? "")
            .split(separator: ",").map(String.init)
        XCTAssertFalse(requested.isEmpty)
        XCTAssertEqual(Set(requested).count, requested.count)
        XCTAssertTrue(Set(requested).isSubset(of:Set(ids)))
        let app = XCUIApplication()
        for id in requested {
            app.launchEnvironment["SPAN_CAPTURE_THEME_TOKEN"] = UUID().uuidString
            app.launch()
            open(id, app)
            XCTAssertEqual(app.staticTexts["glass-renderer"].label,"Native system Liquid Glass")
            Thread.sleep(forTimeInterval:0.8)
            defer { app.terminate() }
            func count() -> String { glassCaptureLabel("interaction-count", app) }
            switch id {
            case "glass-button", "glass-toolbar", "glass-card":
                let label = id == "glass-button" ? "Regular glass action" :
                    id == "glass-toolbar" ? "Add action" : "Explore"
                let control = button(label, app)
                try recordGlassInteraction(id, app: app, target: control,
                    description: "Native system Liquid Glass control activation",
                    before: "Interaction count: 0", after: ["Interaction count: 1"], state: count) {
                    control.press(forDuration: 0.35)
                }
            case "glass-tab-bar":
                let saved = app.tabBars.buttons["Saved"]
                XCTAssertTrue(saved.waitForExistence(timeout: 6))
                try recordGlassInteraction(id, app: app, target: saved,
                    description: "Native system TabView selects Saved",
                    before: "Selected: Home", after: ["Selected: Saved"],
                    state: { glassCaptureLabel("glass-tab-selection", app) }) { saved.tap() }
            case "glass-navigation-bar":
                let details = button("Open details", app)
                try recordGlassInteraction(id, app: app, target: details,
                    description: "Native system navigation pushes detail view",
                    before: "Catalog detail link visible", after: ["Navigation details visible"],
                    state: {
                        if app.staticTexts["Navigation details"].exists &&
                            app.navigationBars["Details"].exists { return "Navigation details visible" }
                        if details.isHittable && app.navigationBars[id].exists { return "Catalog detail link visible" }
                        return "Unknown navigation state"
                    }) { details.tap() }
            case "glass-morphing-controls":
                let control = button("Expand glass controls", app)
                try recordGlassInteraction(id, app: app, target: control,
                    description: "Native GlassEffectContainer expands connected controls",
                    before: "Collapsed", after: ["Expanded"], state: {
                        let value = glassCaptureLabel("glass-morph-state", app)
                        if value == "Expanded" {
                            XCTAssertTrue(app.buttons["Secondary glass action"].isHittable)
                        }
                        return value
                    }) { control.tap() }
            case "glass-sheet":
                let control = button("Open native sheet", app)
                try recordGlassInteraction(id, app: app, target: control,
                    description: "Native system partial-height sheet presentation",
                    before: "Sheet absent", after: ["Native glass sheet visible"],
                    state: {
                        if app.staticTexts["Native glass sheet"].exists && app.buttons["Done"].isHittable {
                            return "Native glass sheet visible"
                        }
                        return control.isHittable ? "Sheet absent" : "Unknown sheet state"
                    }) { control.tap() }
            case "glass-search-bar":
                let search = app.searchFields["Find a place"]
                let action = app.buttons["Search"]
                let target = search.isHittable ? search : action
                try recordGlassInteraction(id, app: app, target: target,
                    description: "Native system searchable enters Ocean and filters actual place results",
                    before: "Ocean and Forest visible", after: ["Ocean visible, Forest absent"], state: {
                        let ocean = app.staticTexts["Ocean"].exists
                        let forest = app.staticTexts["Forest"].exists
                        if ocean && forest { return "Ocean and Forest visible" }
                        if ocean && !forest { return "Ocean visible, Forest absent" }
                        return "Unexpected search results"
                    }) {
                    if !search.isHittable { action.tap() }
                    let field = app.searchFields.firstMatch
                    XCTAssertTrue(field.waitForExistence(timeout: 5))
                    field.tap(); field.typeText("Ocean")
                }
            case "glass-segmented-control":
                let week = button("Week", app)
                try recordGlassInteraction(id, app: app, target: week,
                    description: "System segmented picker changes Day to Week",
                    before: "Selected: Day", after: ["Selected: Week"],
                    state: { glassCaptureLabel("glass-segment-selection", app) }) { week.tap() }
            case "glass-slider":
                let slider = app.sliders.firstMatch
                XCTAssertTrue(slider.waitForExistence(timeout: 5))
                try recordGlassInteraction(id, app: app, target: slider,
                    description: "Native slider adjusted toward 80 percent",
                    before: "Level: 35", after: (70...90).map { "Level: " + String($0) },
                    state: { glassCaptureLabel("glass-slider-value", app) }) {
                    slider.adjust(toNormalizedSliderPosition: 0.8)
                }
            case "glass-switch":
                let toggle = app.switches["Glass notifications"]
                XCTAssertTrue(toggle.waitForExistence(timeout: 5))
                try recordGlassInteraction(id, app: app, target: toggle,
                    description: "Native system switch toggles notifications on",
                    before: "Off", after: ["On"],
                    state: { glassCaptureLabel("glass-switch-value", app) }) { toggle.tap() }
            case "glass-menu":
                let menu = button("Open glass menu", app)
                try recordGlassInteraction(id, app: app, target: menu,
                    description: "Native menu opens and Save runs",
                    before: "Interaction count: 0", after: ["Interaction count: 1"], state: count) {
                    menu.tap(); button("Save", app).tap()
                }
            default:
                XCTFail("Unexpected Glass component " + id)
            }
        }
    }
}
