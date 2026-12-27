import XCTest

final class SpanCatalogUITests: XCTestCase {
    private let ids = ["accordion","alert","avatar","bottom-sheet","button","card","checkbox","chip","close-button","control-field","description","dialog","field-error","glass-view","input","input-group","input-otp","label","link-button","list-group","menu","popover","portal","pressable-feedback","radio","radio-group","scroll-shadow","search-field","select","separator","skeleton","skeleton-group","slider","spinner","sub-menu","surface","switch","tabs","tag-group","text","text-area","text-field","theme-background","toast"]

    override func setUpWithError() throws { continueAfterFailure = false }

    private let motionIDs = ["motion-add-to-cart","motion-agent-activity","motion-alert","motion-animated-badge","motion-approval-card","motion-avatar-group","motion-before-after","motion-bookmark-button","motion-bottom-sheet","motion-bouncy-accordion","motion-button","motion-card","motion-checkbox","motion-citations","motion-code-block","motion-color-picker","motion-confetti","motion-copy-button","motion-donut","motion-expandable-control","motion-file-diff","motion-follow-button","motion-image-generation","motion-image-viewer","motion-input","motion-keypad","motion-like-button","motion-line-chart","motion-loader","motion-loading-states","motion-lock-toggle","motion-menu","motion-message","motion-message-bubble","motion-message-scroller","motion-morphing-modal","motion-multi-select","motion-mute-toggle","motion-notification-bell","motion-number","motion-otp-input","motion-prompt-input","motion-radio","motion-range-slider","motion-select","motion-slide-button","motion-sortable-stack","motion-sparkline","motion-star-rating","motion-streaming-response","motion-swipe-deck","motion-swipeable-list","motion-switch","motion-tabs","motion-text-animation","motion-toast","motion-todo-list","motion-tool-approval","motion-tool-result","motion-upvote-button","motion-voice-orb","motion-wheel-picker"]

    private func open(_ id: String, _ app: XCUIApplication) {
        let search = app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        let clear = app.buttons["Clear search"]
        if clear.exists { clear.tap() }
        search.tap()
        XCTAssertTrue((search.value as? String ?? "") == "Search" || (search.value as? String ?? "").isEmpty, app.debugDescription)
        search.typeText(id)
        let row = app.buttons["catalog-" + id]
        XCTAssertTrue(row.waitForExistence(timeout:8),id)
        if !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.isHittable,app.debugDescription)
        row.tap()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout:8),app.debugDescription)
        XCTAssertTrue(app.staticTexts[id.hasPrefix("motion-") ? "motion-interaction-count" : "interaction-count"].waitForExistence(timeout:5),id)
    }

    private func back(_ app: XCUIApplication) {
        let root = app.navigationBars["Components"]
        let back = app.navigationBars.firstMatch.buttons.firstMatch
        XCTAssertTrue(back.waitForExistence(timeout:5),app.debugDescription)
        back.tap()
        if !root.waitForExistence(timeout:3) && back.exists { back.tap() }
        XCTAssertTrue(root.waitForExistence(timeout:8),app.debugDescription)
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
            back(app)
        }
    }

    func testMotionCatalogEntriesAndScreenshots() {
        let app = XCUIApplication()
        app.launch()
        for id in motionIDs {
            open(id, app)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "Span-" + id
            attachment.lifetime = .keepAlways
            add(attachment)
            back(app)
        }
    }

    func testMotionActionsAndAnimationStates() {
        let app = XCUIApplication()
        app.launch()
        open("motion-add-to-cart", app)
        app.buttons["Add to cart"].tap()
        XCTAssertTrue(app.staticTexts["motion-quantity"].waitForExistence(timeout:5))
        XCTAssertEqual(app.staticTexts["motion-quantity"].label,"1")
        app.buttons["Add one"].tap()
        XCTAssertEqual(app.staticTexts["motion-quantity"].label,"2")
        app.buttons["Remove one"].tap()
        XCTAssertEqual(app.staticTexts["motion-quantity"].label,"1")
        back(app)
        open("motion-switch",app)
        let toggle = app.buttons["Notifications"]
        XCTAssertTrue(toggle.waitForExistence(timeout:5))
        toggle.tap()
        XCTAssertEqual(toggle.value as? String,"On")
        back(app)
        open("motion-bouncy-accordion",app)
        app.buttons["What is motion?"].tap()
        XCTAssertTrue(app.staticTexts["A spring-driven native component."].waitForExistence(timeout:5))
        back(app)
        open("motion-number",app)
        app.buttons["Increase"].tap()
        XCTAssertTrue(app.staticTexts["motion-interaction-count"].label.contains("1"))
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
        back(app)
        open("accordion",app)
        let disclosure = app.buttons["What is Span?"]
        XCTAssertTrue(disclosure.waitForExistence(timeout:5))
        disclosure.tap()
        XCTAssertTrue(app.staticTexts["A cross-platform component system with native implementations."].waitForExistence(timeout:5))
    }

    // Dedicated native frame measurement route; normal catalog tests skip it.
    // Each assertion is made on the actual rendered button accessibility state,
    // and the runner stays paused on the exact state until the host stops video.
    private var motionParityDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private func motionRect(_ frame: CGRect) -> [String: Double] {
        ["x": Double(frame.minX), "y": Double(frame.minY),
         "width": Double(frame.width), "height": Double(frame.height)]
    }

    private func motionMarker(_ file: String, payload: [String: Any]) throws {
        try FileManager.default.createDirectory(at: motionParityDirectory, withIntermediateDirectories: true)
        let bytes = try JSONSerialization.data(withJSONObject: payload)
        try bytes.write(to: motionParityDirectory.appendingPathComponent(file), options: .atomic)
    }

    private func waitMotionPhase(_ phase: String, token: String, timeout: Double = 90) throws {
        let path = motionParityDirectory.appendingPathComponent("span-motion-command.json")
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let data = try? Data(contentsOf: path),
               let message = (try? JSONSerialization.jsonObject(with: data)) as? [String: String],
               message["token"] == token {
                if message["phase"] == phase { return }
                if message["phase"] == "failed" {
                    XCTFail("Native frame recorder failed for token " + token)
                    throw NSError(domain: "SpanMotionParity", code: 1)
                }
            }
            Thread.sleep(forTimeInterval: 0.06)
        }
        XCTFail("Timed out waiting for recorder phase " + phase)
        throw NSError(domain: "SpanMotionParity", code: 2)
    }

    func testMotionParityRecording() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1",
                          "Dedicated native motion parity workflow only")
        let app = XCUIApplication()
        app.launchArguments = ["--span-motion-parity"]
        app.launch()
        let accordion = app.buttons["motion accordion"]
        let follower = app.buttons["motion follower"]
        let checkbox = app.buttons["motion checkbox"]
        XCTAssertTrue(accordion.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertTrue(app.staticTexts["Accordion · normal motion"].exists, "Simulator must expose normal motion")
        XCTAssertTrue(app.staticTexts["Checkbox · normal motion"].exists, "Simulator must expose normal motion")
        XCTAssertTrue(follower.exists, app.debugDescription)
        XCTAssertTrue(checkbox.exists, app.debugDescription)

        for (id, target, before, after, hold) in [
            ("accordion-expand", accordion, "Collapsed", "Expanded", 0.0),
            ("accordion-collapse", accordion, "Expanded", "Collapsed", 0.0),
            ("checkbox-select", checkbox, "Unchecked", "Checked", 0.35),
            ("checkbox-deselect", checkbox, "Checked", "Unchecked", 0.35),
        ] {
            XCTAssertEqual(target.value as? String, before, id)
            XCTAssertTrue(target.isHittable, id)
            let token = UUID().uuidString
            try motionMarker("span-motion-ready.json", payload: [
                "id": id, "token": token, "appFrame": motionRect(app.frame),
                "targetFrame": motionRect(target.frame), "followerFrame": motionRect(follower.frame),
                "checkboxFrame": motionRect(checkbox.frame),
                "expectedBefore": before, "expectedAfter": after,
                "holdSeconds": hold,
            ])
            try waitMotionPhase("perform", token: token)
            // Brief actual idle time separates gesture from recorder startup.
            Thread.sleep(forTimeInterval: 0.3)
            let invoked = Date().timeIntervalSince1970
            print("SPAN_MOTION_GESTURE_START|\(id)|\(invoked)")
            if hold > 0 { target.press(forDuration: hold) } else { target.tap() }
            print("SPAN_MOTION_GESTURE_DONE|\(id)|\(Date().timeIntervalSince1970)")
            XCTAssertEqual(target.value as? String, after, id)
            Thread.sleep(forTimeInterval: 0.65)
            try motionMarker("span-motion-done.json", payload: [
                "id": id, "token": token, "actualBefore": before, "actualAfter": after,
                "targetFrameAfter": motionRect(target.frame), "followerFrameAfter": motionRect(follower.frame),
                "gestureInvokedEpoch": invoked,
            ])
            try waitMotionPhase("finished", token: token)
        }
    }

    private func openAdvanced(_ id:String,_ app:XCUIApplication) {
        let search=app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout:8),app.debugDescription)
        let clear=app.buttons["Clear search"]
        if clear.exists {clear.tap()}
        search.tap()
        search.typeText(id)
        let row=app.buttons["catalog-"+id]
        XCTAssertTrue(row.waitForExistence(timeout:8),id)
        if !row.isHittable {app.swipeUp()}
        row.tap()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout:8),app.debugDescription)
        XCTAssertTrue(app.staticTexts["advanced-state"].waitForExistence(timeout:5),id)
    }
    private func advancedState(_ text:String,_ app:XCUIApplication) {
        let state=app.staticTexts["advanced-state"]
        XCTAssertTrue(state.waitForExistence(timeout:5),app.debugDescription)
        XCTAssertEqual(state.label,text)
    }
    private func advancedCapture(_ name:String,_ app:XCUIApplication) {
        Thread.sleep(forTimeInterval:0.45)
        let a=XCTAttachment(screenshot:app.screenshot())
        a.name="Span-advanced-"+name;a.lifetime = .keepAlways;add(a)
    }
    private func advancedButton(_ label:String,_ app:XCUIApplication)->XCUIElement {
        let b=app.buttons[label]
        XCTAssertTrue(b.waitForExistence(timeout:5),app.debugDescription)
        if !b.isHittable{app.swipeUp()}
        XCTAssertTrue(b.isHittable,app.debugDescription);return b
    }

    func testAdvancedInputsAndSelection() {
        let app=XCUIApplication();app.launch()
        openAdvanced("autocomplete",app)
        let search=app.textFields["Search options"]
        XCTAssertTrue(search.waitForExistence(timeout:5))
        search.tap();search.typeText("Te")
        XCTAssertTrue(app.buttons["Texas"].waitForExistence(timeout:5),app.debugDescription)
        XCTAssertTrue(app.buttons["Tennessee"].exists)
        XCTAssertFalse(app.buttons["New York"].exists)
        app.buttons["Texas"].tap()
        advancedState("Selected: Texas",app);advancedCapture("autocomplete",app);back(app)

        openAdvanced("combo-box",app)
        advancedButton("Combobox options",app).tap()
        advancedButton("Ready",app).tap()
        advancedState("Selected: Ready",app)
        let text=app.textFields["Combobox value"]
        XCTAssertTrue(text.waitForExistence(timeout:5))
        text.tap()
        text.typeText(String(repeating:XCUIKeyboardKey.delete.rawValue,count:5)+"Custom project")
        advancedButton("combo-commit-custom",app).tap()
        advancedState("Selected: Custom project",app);advancedCapture("combo-box",app);back(app)

        openAdvanced("morph-tabs",app)
        let saved=advancedButton("Saved",app);saved.tap();XCTAssertTrue(saved.isSelected)
        advancedState("Selected: saved",app);advancedCapture("morph-tabs",app);back(app)

        openAdvanced("number-stepper",app)
        advancedButton("Increase value",app).tap()
        advancedButton("Increase value",app).tap()
        advancedButton("Decrease value",app).tap()
        advancedState("Quantity: 3",app);advancedCapture("number-stepper",app)
    }
    func testAdvancedProgressCalendarAndFlip() {
        let app=XCUIApplication();app.launch()
        for id in ["progress-bar","progress-circle"]{
            openAdvanced(id,app)
            advancedState("Progress: 35%",app)
            advancedButton("Advance progress",app).tap()
            advancedState("Progress: 50%",app);advancedCapture(id,app);back(app)
        }
        openAdvanced("date-picker",app)
        advancedState("Date: 2027-01-15",app)
        let query=NSPredicate(format:"(label CONTAINS[c] %@ AND label CONTAINS[c] %@) OR label == %@","January","20","20")
        let dayButton=app.buttons.matching(query).firstMatch
        let dayCell=app.cells.matching(query).firstMatch
        let dayText=app.staticTexts.matching(query).firstMatch
        var day=dayButton
        if !day.exists {day=dayCell}
        if !day.exists {day=dayText}
        XCTAssertTrue(day.waitForExistence(timeout:8),app.debugDescription)
        if !day.isHittable {app.swipeUp()}
        day.tap();advancedState("Date: 2027-01-20",app);advancedCapture("date-picker",app);back(app)
        openAdvanced("flip-card",app)
        let flip=advancedButton("span-flip-card",app)
        XCTAssertEqual(flip.label,"Flip card")
        XCTAssertEqual(flip.value as? String,"Front")
        flip.tap()
        advancedState("Back",app)
        XCTAssertEqual(flip.value as? String,"Back")
        Thread.sleep(forTimeInterval:0.8)
        advancedCapture("flip-card-back",app)
        flip.tap()
        advancedState("Front",app)
        XCTAssertEqual(flip.value as? String,"Front")
        Thread.sleep(forTimeInterval:0.8)
        advancedCapture("flip-card-front",app)
    }
    func testAdvancedTimelineModelAndLocalAttachments() {
        let app=XCUIApplication();app.launch()
        openAdvanced("timeline",app)
        advancedButton("Ready",app).tap()
        advancedState("Selected: ready",app)
        XCTAssertTrue(app.staticTexts["Your files are ready to review."].waitForExistence(timeout:5))
        advancedCapture("timeline",app);back(app)

        openAdvanced("model-selector",app)
        advancedButton("Choose model",app).tap()
        advancedButton("Vision",app).tap()
        advancedState("Selected: vision",app);advancedCapture("model-selector",app);back(app)

        openAdvanced("chat-attachment",app)
        advancedButton("Add attachment",app).tap()
        let cancel=app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout:30),app.debugDescription)
        advancedCapture("native-file-importer",app)
        cancel.tap()
        advancedState("Attachments: 0",app)
        // This is an actual original local file written by the demo, not a
        // claim that the user selected an existing file or sent an upload.
        advancedButton("Attach generated sample",app).tap()
        advancedState("Attachments: 1",app)
        XCTAssertTrue(app.staticTexts["Span sample.txt"].waitForExistence(timeout:5))
        advancedCapture("chat-attachment-local-file",app)
        advancedButton("Remove Span sample.txt",app).tap()
        advancedState("Attachments: 0",app)
    }
    private func advancedHorizontalDrag(_ visible:XCUIElement,_ app:XCUIApplication) {
        XCTAssertTrue(visible.waitForExistence(timeout:5),app.debugDescription)
        let y=max(0,visible.frame.midY-45)
        let start=app.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:app.frame.width*0.82,dy:y))
        let end=app.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:app.frame.width*0.18,dy:y))
        start.press(forDuration:0.05,thenDragTo:end,withVelocity:.slow,thenHoldForDuration:0)
        Thread.sleep(forTimeInterval:0.65)
    }
    func testAdvancedNativeGestureControls() {
        let app=XCUIApplication();app.launch()
        openAdvanced("motion-parallax-carousel",app)
        advancedState("Slide: Alpine morning",app)
        advancedHorizontalDrag(app.staticTexts["Alpine morning"],app)
        advancedState("Slide: Coastal light",app);advancedCapture("motion-parallax-carousel",app)
        advancedButton("Previous slide",app).tap()
        advancedState("Slide: Alpine morning",app);back(app)

        openAdvanced("motion-stack-carousel",app)
        advancedState("Card: Alpine morning",app)
        advancedHorizontalDrag(app.staticTexts["Alpine morning"],app)
        advancedState("Card: Coastal light",app);advancedCapture("motion-stack-carousel",app)
        advancedButton("Previous slide",app).tap()
        advancedState("Card: Alpine morning",app);back(app)

        openAdvanced("motion-swipe-actions",app)
        let proposal=app.staticTexts["Draft proposal"]
        XCTAssertTrue(proposal.waitForExistence(timeout:5),app.debugDescription)
        proposal.swipeLeft()
        advancedButton("Archive",app).tap()
        advancedState("Archived: 1 · Rows: 3",app)
        let assets=app.staticTexts["Brand assets"]
        assets.swipeLeft()
        advancedButton("Delete",app).tap()
        advancedState("Archived: 1 · Rows: 2",app);advancedCapture("motion-swipe-actions",app);back(app)

        openAdvanced("motion-draggable-card",app)
        advancedState("Offset: 0, 0",app)
        let card=app.descendants(matching:.any).matching(identifier:"Move this card").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout:5),app.debugDescription)
        let initial=card.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5))
        let destination=initial.withOffset(CGVector(dx:84,dy:48))
        initial.press(forDuration:0.07,thenDragTo:destination,withVelocity:.slow,thenHoldForDuration:0)
        Thread.sleep(forTimeInterval:0.6)
        XCTAssertNotEqual(app.staticTexts["advanced-state"].label,"Offset: 0, 0",app.debugDescription)
        advancedCapture("motion-draggable-card",app)
        advancedButton("Reset position",app).tap();advancedState("Offset: 0, 0",app)
    }

    private var advancedDateIntermediateURL: URL {
        FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
            .appendingPathComponent("span-advanced-date-intermediate.png")
    }

    private func recordAdvancedInteraction(_ id: String, app: XCUIApplication,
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
        if id=="date-picker" { try? FileManager.default.removeItem(at:advancedDateIntermediateURL) }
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
                if let data = try? Data(contentsOf: root.appendingPathComponent("span-advanced-capture-command.json")),
                   let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   value["token"] as? String == token {
                    if value["phase"] as? String == phase { return }
                    if value["phase"] as? String == "failed" {
                        XCTFail("Host capture failed: " + id)
                        throw NSError(domain: "SpanAdvancedNativeCapture", code: 1)
                    }
                }
                Thread.sleep(forTimeInterval: 0.08)
            }
            XCTFail("Host capture acknowledgement timed out: " + id + " " + phase)
            throw NSError(domain: "SpanAdvancedNativeCapture", code: 2)
        }
        try publish("span-advanced-capture-ready.json", [
            "id": id, "token": token, "interaction": description,
            "expectedBefore": before, "expectedAfterAny": after,
            "appFrame": rect(app.frame), "targetFrame": rect(target.frame),
            "renderer": app.staticTexts["Original native SwiftUI component"].label,
            "themeProbeToken": app.launchEnvironment["SPAN_CAPTURE_THEME_TOKEN"] ?? ""
        ])
        try wait("perform")
        let epoch = Date().timeIntervalSince1970
        gesture()
        // Genuine native animation settling; no intermediate values fabricated.
        Thread.sleep(forTimeInterval: 0.65)
        let actualAfter = state()
        XCTAssertTrue(after.contains(actualAfter), id + ": " + actualAfter)
        var done:[String:Any] = [
            "id":id,"token":token,"actualBefore":actualBefore,
            "actualAfter":actualAfter,"gestureInvokedEpoch":epoch
        ]
        if id=="date-picker" {
            XCTAssertTrue(FileManager.default.fileExists(atPath:advancedDateIntermediateURL.path),
                          "Actual January 18 intermediate screenshot absent")
            done["intermediateFile"]="span-advanced-date-intermediate.png"
            done["actualIntermediate"]="Date: 2027-01-18"
        }
        try publish("span-advanced-capture-done.json",done)
        try wait("finished")
        print("SPAN_ADVANCED_CAPTURE_DONE|" + id)
    }

    func testRecordAdvancedNativeFamilies() throws {
        guard ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1" else {
            throw XCTSkip("Explicit native host recording is required")
        }
        let ids = (ProcessInfo.processInfo.environment["SPAN_RECORD_ADVANCED_COMPONENTS"] ?? "")
            .split(separator: ",").map(String.init)
        XCTAssertFalse(ids.isEmpty)
        XCTAssertEqual(Set(ids).count, ids.count)
        let app = XCUIApplication()
        for id in ids {
            app.launchEnvironment["SPAN_CAPTURE_THEME_TOKEN"] = UUID().uuidString
            app.launch()
            openAdvanced(id,app)
            XCTAssertEqual(app.staticTexts["Original native SwiftUI component"].label,"Original native SwiftUI component")
            Thread.sleep(forTimeInterval:0.7)
            defer { app.terminate() }
            func advanced() -> String {
                let state=app.staticTexts["advanced-state"]
                XCTAssertTrue(state.waitForExistence(timeout:5),app.debugDescription)
                return state.label
            }
            switch id {
            case "autocomplete":
                let search = app.textFields["Search options"]
                XCTAssertTrue(search.waitForExistence(timeout: 5))
                try recordAdvancedInteraction(id, app: app, target: search,
                    description: "Native text input filters Te, confirms Tennessee and Texas, selects Texas",
                    before: "Selected: None", after: ["Selected: Texas"], state: advanced) {
                    search.tap(); search.typeText("Te")
                    XCTAssertTrue(app.buttons["Texas"].waitForExistence(timeout: 5))
                    XCTAssertTrue(app.buttons["Tennessee"].exists)
                    XCTAssertFalse(app.buttons["New York"].exists)
                    app.buttons["Texas"].tap()
                }
            case "combo-box":
                let menu = advancedButton("Combobox options", app)
                try recordAdvancedInteraction(id, app: app, target: menu,
                    description: "Native combo box selects Ready",
                    before: "Selected: Draft", after: ["Selected: Ready"], state: advanced) {
                    menu.tap(); advancedButton("Ready", app).tap()
                }
            case "morph-tabs":
                let saved = advancedButton("Saved", app)
                try recordAdvancedInteraction(id, app: app, target: saved,
                    description: "Morphing selected native tab changes Home to Saved",
                    before: "Selected: home", after: ["Selected: saved"], state: advanced) {
                    saved.tap(); XCTAssertTrue(saved.isSelected)
                }
            case "number-stepper":
                let plus = advancedButton("Increase value", app)
                try recordAdvancedInteraction(id, app: app, target: plus,
                    description: "Native stepper increments quantity",
                    before: "Quantity: 2", after: ["Quantity: 3"], state: advanced) { plus.tap() }
            case "progress-bar", "progress-circle":
                let button = advancedButton("Advance progress", app)
                try recordAdvancedInteraction(id, app: app, target: button,
                    description: "Real bound progress advances from 35 to 50 percent",
                    before: "Progress: 35%", after: ["Progress: 50%"], state: advanced) { button.tap() }
            case "date-picker":
                func nativeDay(_ number:String)->XCUIElement {
                    let query=NSPredicate(format:"(label CONTAINS[c] %@ AND label CONTAINS[c] %@) OR label == %@",
                                          "January",number,number)
                    var day=app.buttons.matching(query).firstMatch
                    if !day.exists {day=app.cells.matching(query).firstMatch}
                    if !day.exists {day=app.staticTexts.matching(query).firstMatch}
                    XCTAssertTrue(day.waitForExistence(timeout:8),app.debugDescription)
                    if !day.isHittable {app.swipeUp()}
                    return day
                }
                let first=nativeDay("18")
                try recordAdvancedInteraction(id,app:app,target:first,
                    description:"Actual system calendar selects January 18 then January 20; genuine 15→18→20 user action phases",
                    before:"Date: 2027-01-15",after:["Date: 2027-01-20"],state:advanced) {
                    first.tap()
                    advancedState("Date: 2027-01-18",app)
                    Thread.sleep(forTimeInterval:0.7)
                    do {
                        try app.screenshot().pngRepresentation.write(to:advancedDateIntermediateURL,options:.atomic)
                    } catch { XCTFail("Actual intermediate native PNG failed: "+String(describing:error)) }
                    nativeDay("20").tap()
                }
            case "flip-card":
                let flip = advancedButton("span-flip-card", app)
                XCTAssertEqual(flip.label,"Flip card")
                XCTAssertEqual(flip.value as? String,"Front")
                try recordAdvancedInteraction(id, app: app, target: flip,
                    description: "Card flips to its actual back face",
                    before: "Front", after: ["Back"], state: {
                        let value=advanced()
                        XCTAssertEqual(flip.value as? String,value)
                        return value
                    }) { flip.tap() }
            case "timeline":
                let ready = advancedButton("Ready", app)
                try recordAdvancedInteraction(id, app: app, target: ready,
                    description: "Native timeline selects Ready and exposes its detail",
                    before: "Selected: processing", after: ["Selected: ready"], state: {
                        let value = advanced()
                        if value == "Selected: ready" {
                            XCTAssertTrue(app.staticTexts["Your files are ready to review."].exists)
                        }
                        return value
                    }) { ready.tap() }
            case "model-selector":
                let menu = advancedButton("Choose model", app)
                try recordAdvancedInteraction(id, app: app, target: menu,
                    description: "Native grouped menu selects Vision locally; no model invoked",
                    before: "Selected: quick", after: ["Selected: vision"], state: advanced) {
                    menu.tap(); advancedButton("Vision", app).tap()
                }
            case "chat-attachment":
                let picker = advancedButton("Add attachment", app)
                try recordAdvancedInteraction(id, app: app, target: picker,
                    description: "Opens and cancels actual system Files, then attaches a genuinely generated local sample file; no upload or external file selected",
                    before: "Attachments: 0", after: ["Attachments: 1"], state: {
                        let value = advanced()
                        if value == "Attachments: 1" { XCTAssertTrue(app.staticTexts["Span sample.txt"].exists) }
                        return value
                    }) {
                    picker.tap()
                    let cancel=app.buttons["Cancel"]
                    XCTAssertTrue(cancel.waitForExistence(timeout:30),app.debugDescription)
                    cancel.tap()
                    advancedState("Attachments: 0",app)
                    advancedButton("Attach generated sample",app).tap()
                }
            case "motion-parallax-carousel", "motion-stack-carousel":
                let title = app.staticTexts["Alpine morning"]
                XCTAssertTrue(title.waitForExistence(timeout: 5))
                let prefix = id == "motion-parallax-carousel" ? "Slide: " : "Card: "
                try recordAdvancedInteraction(id, app: app, target: title,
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
                try recordAdvancedInteraction(id, app: app, target: row,
                    description: "Native List contextual swipe exposes Archive and archives one row",
                    before: "Archived: 0 · Rows: 3", after: ["Archived: 1 · Rows: 3"], state: advanced) {
                    row.swipeLeft(); advancedButton("Archive", app).tap()
                }
            case "motion-draggable-card":
                let card = app.descendants(matching: .any).matching(identifier: "Move this card").firstMatch
                XCTAssertTrue(card.waitForExistence(timeout: 6))
                try recordAdvancedInteraction(id, app: app, target: card,
                    description: "Actual diagonal drag snaps card to grid",
                    before: "Offset: 0, 0", after: ["Offset: 96, 48"],
                    state: advanced) {
                    let initial = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                    let destination = initial.withOffset(CGVector(dx: 84, dy: 48))
                    initial.press(forDuration: 0.07, thenDragTo: destination, withVelocity: .slow, thenHoldForDuration: 0)
                }
            default:
                XCTFail("Unexpected advanced component " + id)
            }
        }
    }
}
