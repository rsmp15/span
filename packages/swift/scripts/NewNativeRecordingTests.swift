// Draft native UI recording integration for the exact combined source.
// Include in SpanCatalogUITests.swift after verified Glass and Advanced source merges.
// This is not part of the standalone tooling branch's XCTest target.
extension SpanCatalogUITests {
    private func newCaptureOpen(_ id: String, _ app: XCUIApplication) {
        let search = app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), app.debugDescription)
        search.tap()
        search.typeText(id)
        let item = app.buttons["catalog-" + id]
        XCTAssertTrue(item.waitForExistence(timeout: 8), app.debugDescription)
        if !item.isHittable { app.swipeUp() }
        item.tap()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout: 8), app.debugDescription)
        if id.hasPrefix("glass-") {
            let renderer = app.staticTexts["glass-renderer"]
            XCTAssertTrue(renderer.waitForExistence(timeout: 5))
            if #available(iOS 26.0, *) {
                XCTAssertEqual(renderer.label, "Native system Liquid Glass")
            } else {
                XCTAssertEqual(renderer.label, "Standard controls and Material fallback")
            }
        } else {
            XCTAssertTrue(app.staticTexts["advanced-state"].waitForExistence(timeout: 5))
        }
        // This is actual native route settling, before the recorder starts.
        Thread.sleep(forTimeInterval: 0.7)
    }

    private func newCaptureButton(_ label: String, _ app: XCUIApplication) -> XCUIElement {
        let item = app.buttons[label]
        XCTAssertTrue(item.waitForExistence(timeout: 6), app.debugDescription)
        if !item.isHittable { app.swipeUp() }
        XCTAssertTrue(item.isHittable, app.debugDescription)
        return item
    }

    private func newCaptureLabel(_ identifier: String, _ app: XCUIApplication) -> String {
        let item = app.staticTexts[identifier]
        XCTAssertTrue(item.waitForExistence(timeout: 5), app.debugDescription)
        return item.label
    }

    private func recordNewInteraction(_ id: String, app: XCUIApplication,
                                      target: XCUIElement, description: String,
                                      before: String, after: [String],
                                      state: () -> String, gesture: () -> Void) throws {
        XCTAssertTrue(target.exists, app.debugDescription)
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
        func wait(_ phase: String, timeout: Double = 90) throws {
            let end = Date().addingTimeInterval(timeout)
            while Date() < end {
                if let data = try? Data(contentsOf: root.appendingPathComponent("span-new-capture-command.json")),
                   let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   value["token"] as? String == token {
                    if value["phase"] as? String == phase { return }
                    if value["phase"] as? String == "failed" {
                        XCTFail("Host capture failed: " + id)
                        throw NSError(domain: "SpanNewNativeCapture", code: 1)
                    }
                }
                Thread.sleep(forTimeInterval: 0.08)
            }
            XCTFail("Host capture acknowledgement timed out: " + id + " " + phase)
            throw NSError(domain: "SpanNewNativeCapture", code: 2)
        }
        try publish("span-new-capture-ready.json", [
            "id": id, "token": token, "interaction": description,
            "expectedBefore": before, "expectedAfterAny": after,
            "appFrame": rect(app.frame), "targetFrame": rect(target.frame)
        ])
        try wait("perform")
        let epoch = Date().timeIntervalSince1970
        gesture()
        // Genuine native animation settling; no intermediate values fabricated.
        Thread.sleep(forTimeInterval: 0.65)
        let actualAfter = state()
        XCTAssertTrue(after.contains(actualAfter), id + ": " + actualAfter)
        try publish("span-new-capture-done.json", [
            "id": id, "token": token, "actualBefore": actualBefore,
            "actualAfter": actualAfter, "gestureInvokedEpoch": epoch
        ])
        try wait("finished")
        print("SPAN_NEW_CAPTURE_DONE|" + id)
    }

    func testRecordNewNativeFamilies() throws {
        guard ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1" else {
            throw XCTSkip("Explicit native host recording is required")
        }
        let ids = (ProcessInfo.processInfo.environment["SPAN_RECORD_NEW_COMPONENTS"] ?? "")
            .split(separator: ",").map(String.init)
        XCTAssertFalse(ids.isEmpty)
        XCTAssertEqual(Set(ids).count, ids.count)
        let app = XCUIApplication()
        for id in ids {
            app.launch()
            newCaptureOpen(id, app)
            defer { app.terminate() }
            func advanced() -> String { newCaptureLabel("advanced-state", app) }
            func count() -> String { newCaptureLabel("interaction-count", app) }
            switch id {
            case "glass-button", "glass-toolbar", "glass-card":
                let label = id == "glass-button" ? "Regular glass action" :
                    id == "glass-toolbar" ? "Add action" : "Explore"
                let button = newCaptureButton(label, app)
                try recordNewInteraction(id, app: app, target: button,
                    description: "Native system Liquid Glass control activation",
                    before: "Interaction count: 0", after: ["Interaction count: 1"], state: count) {
                    button.press(forDuration: 0.35)
                }
            case "glass-tab-bar":
                let saved = app.tabBars.buttons["Saved"]
                XCTAssertTrue(saved.waitForExistence(timeout: 6))
                try recordNewInteraction(id, app: app, target: saved,
                    description: "Native system TabView selects Saved",
                    before: "Selected: Home", after: ["Selected: Saved"],
                    state: { newCaptureLabel("glass-tab-selection", app) }) { saved.tap() }
            case "glass-navigation-bar":
                let details = newCaptureButton("Open details", app)
                try recordNewInteraction(id, app: app, target: details,
                    description: "Native system navigation pushes detail view",
                    before: "Catalog detail link visible", after: ["Navigation details visible"],
                    state: {
                        if app.staticTexts["Navigation details"].exists &&
                            app.navigationBars["Details"].exists { return "Navigation details visible" }
                        if details.isHittable && app.navigationBars[id].exists { return "Catalog detail link visible" }
                        return "Unknown navigation state"
                    }) { details.tap() }
            case "glass-morphing-controls":
                let button = newCaptureButton("Expand glass controls", app)
                try recordNewInteraction(id, app: app, target: button,
                    description: "Native GlassEffectContainer expands connected controls",
                    before: "Collapsed", after: ["Expanded"], state: {
                        let value = newCaptureLabel("glass-morph-state", app)
                        if value == "Expanded" {
                            XCTAssertTrue(app.buttons["Secondary glass action"].isHittable)
                        }
                        return value
                    }) { button.tap() }
            case "glass-sheet":
                let button = newCaptureButton("Open native sheet", app)
                try recordNewInteraction(id, app: app, target: button,
                    description: "Native system partial-height sheet presentation",
                    before: "Sheet absent", after: ["Native glass sheet visible"],
                    state: {
                        if app.staticTexts["Native glass sheet"].exists && app.buttons["Done"].isHittable {
                            return "Native glass sheet visible"
                        }
                        return button.isHittable ? "Sheet absent" : "Unknown sheet state"
                    }) { button.tap() }
            case "glass-search-bar":
                let search = app.searchFields["Find a place"]
                let action = app.buttons["Search"]
                let target = search.isHittable ? search : action
                try recordNewInteraction(id, app: app, target: target,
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
                let week = newCaptureButton("Week", app)
                try recordNewInteraction(id, app: app, target: week,
                    description: "System segmented picker changes Day to Week",
                    before: "Selected: Day", after: ["Selected: Week"],
                    state: { newCaptureLabel("glass-segment-selection", app) }) { week.tap() }
            case "glass-slider":
                let slider = app.sliders.firstMatch
                XCTAssertTrue(slider.waitForExistence(timeout: 5))
                try recordNewInteraction(id, app: app, target: slider,
                    description: "Native slider adjusted toward 80 percent",
                    before: "Level: 35", after: (70...90).map { "Level: " + String($0) },
                    state: { newCaptureLabel("glass-slider-value", app) }) {
                    slider.adjust(toNormalizedSliderPosition: 0.8)
                }
            case "glass-switch":
                let toggle = app.switches["Glass notifications"]
                XCTAssertTrue(toggle.waitForExistence(timeout: 5))
                try recordNewInteraction(id, app: app, target: toggle,
                    description: "Native system switch toggles notifications on",
                    before: "Off", after: ["On"],
                    state: { newCaptureLabel("glass-switch-value", app) }) { toggle.tap() }
            case "glass-menu":
                let menu = newCaptureButton("Open glass menu", app)
                try recordNewInteraction(id, app: app, target: menu,
                    description: "Native menu opens and Save runs",
                    before: "Interaction count: 0", after: ["Interaction count: 1"], state: count) {
                    menu.tap(); newCaptureButton("Save", app).tap()
                }
            case "autocomplete":
                let search = app.textFields["Search options"]
                XCTAssertTrue(search.waitForExistence(timeout: 5))
                try recordNewInteraction(id, app: app, target: search,
                    description: "Native text input filters Te, confirms Tennessee and Texas, selects Texas",
                    before: "Selected: None", after: ["Selected: Texas"], state: advanced) {
                    search.tap(); search.typeText("Te")
                    XCTAssertTrue(app.buttons["Texas"].waitForExistence(timeout: 5))
                    XCTAssertTrue(app.buttons["Tennessee"].exists)
                    XCTAssertFalse(app.buttons["New York"].exists)
                    app.buttons["Texas"].tap()
                }
            case "combo-box":
                let menu = newCaptureButton("Combobox options", app)
                try recordNewInteraction(id, app: app, target: menu,
                    description: "Native combo box selects Ready",
                    before: "Selected: Draft", after: ["Selected: Ready"], state: advanced) {
                    menu.tap(); newCaptureButton("Ready", app).tap()
                }
            case "morph-tabs":
                let saved = newCaptureButton("Saved", app)
                try recordNewInteraction(id, app: app, target: saved,
                    description: "Morphing selected native tab changes Home to Saved",
                    before: "Selected: home", after: ["Selected: saved"], state: advanced) {
                    saved.tap(); XCTAssertTrue(saved.isSelected)
                }
            case "number-stepper":
                let plus = newCaptureButton("Increase value", app)
                try recordNewInteraction(id, app: app, target: plus,
                    description: "Native stepper increments quantity",
                    before: "Quantity: 2", after: ["Quantity: 3"], state: advanced) { plus.tap() }
            case "progress-bar", "progress-circle":
                let button = newCaptureButton("Advance progress", app)
                try recordNewInteraction(id, app: app, target: button,
                    description: "Real bound progress advances from 35 to 50 percent",
                    before: "Progress: 35%", after: ["Progress: 50%"], state: advanced) { button.tap() }
            case "date-picker":
                let query = NSPredicate(format: "(label CONTAINS[c] %@ AND label CONTAINS[c] %@) OR label == %@",
                                        "January", "20", "20")
                var day = app.buttons.matching(query).firstMatch
                if !day.exists { day = app.cells.matching(query).firstMatch }
                if !day.exists { day = app.staticTexts.matching(query).firstMatch }
                XCTAssertTrue(day.waitForExistence(timeout: 8), app.debugDescription)
                if !day.isHittable { app.swipeUp() }
                try recordNewInteraction(id, app: app, target: day,
                    description: "System graphical date picker selects January 20",
                    before: "Date: 2027-01-15", after: ["Date: 2027-01-20"], state: advanced) { day.tap() }
            case "flip-card":
                let flip = newCaptureButton("Flip card", app)
                try recordNewInteraction(id, app: app, target: flip,
                    description: "Card flips to its actual back face",
                    before: "Front", after: ["Back"], state: advanced) { flip.tap() }
            case "timeline":
                let ready = newCaptureButton("Ready", app)
                try recordNewInteraction(id, app: app, target: ready,
                    description: "Native timeline selects Ready and exposes its detail",
                    before: "Selected: processing", after: ["Selected: ready"], state: {
                        let value = advanced()
                        if value == "Selected: ready" {
                            XCTAssertTrue(app.staticTexts["Your files are ready to review."].exists)
                        }
                        return value
                    }) { ready.tap() }
            case "model-selector":
                let menu = newCaptureButton("Choose model", app)
                try recordNewInteraction(id, app: app, target: menu,
                    description: "Native grouped menu selects Vision locally; no model invoked",
                    before: "Selected: quick", after: ["Selected: vision"], state: advanced) {
                    menu.tap(); newCaptureButton("Vision", app).tap()
                }
            case "chat-attachment":
                let sample = newCaptureButton("Attach generated sample", app)
                try recordNewInteraction(id, app: app, target: sample,
                    description: "Adds an actual generated original local sample file; no upload",
                    before: "Attachments: 0", after: ["Attachments: 1"], state: {
                        let value = advanced()
                        if value == "Attachments: 1" { XCTAssertTrue(app.staticTexts["Span sample.txt"].exists) }
                        return value
                    }) { sample.tap() }
            case "motion-parallax-carousel", "motion-stack-carousel":
                let title = app.staticTexts["Alpine morning"]
                XCTAssertTrue(title.waitForExistence(timeout: 5))
                let prefix = id == "motion-parallax-carousel" ? "Slide: " : "Card: "
                try recordNewInteraction(id, app: app, target: title,
                    description: "Actual horizontal drag to Coastal light",
                    before: prefix + "Alpine morning", after: [prefix + "Coastal light"], state: advanced) {
                    let y = max(0, title.frame.midY-45)
                    let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.width*0.82, dy: y))
                    let end = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.width*0.18, dy: y))
                    start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0)
                }
            case "motion-swipe-actions":
                let row = app.staticTexts["Draft proposal"]
                XCTAssertTrue(row.waitForExistence(timeout: 5))
                try recordNewInteraction(id, app: app, target: row,
                    description: "Native List contextual swipe exposes Archive and archives one row",
                    before: "Archived: 0 · Rows: 3", after: ["Archived: 1 · Rows: 3"], state: advanced) {
                    row.swipeLeft(); newCaptureButton("Archive", app).tap()
                }
            case "motion-draggable-card":
                let card = app.descendants(matching: .any).matching(identifier: "Move this card").firstMatch
                XCTAssertTrue(card.waitForExistence(timeout: 6))
                try recordNewInteraction(id, app: app, target: card,
                    description: "Actual diagonal drag snaps card to grid",
                    before: "Offset: 0, 0", after: ["Offset: 72, 48","Offset: 96, 48","Offset: 72, 24","Offset: 96, 24"],
                    state: advanced) {
                    let initial = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                    let destination = initial.withOffset(CGVector(dx: 84, dy: 48))
                    initial.press(forDuration: 0.07, thenDragTo: destination, withVelocity: .slow, thenHoldForDuration: 0)
                }
            default:
                XCTFail("Unexpected new component " + id)
            }
        }
    }
}
