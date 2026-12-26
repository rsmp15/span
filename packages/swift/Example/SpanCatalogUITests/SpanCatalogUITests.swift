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
        XCTAssertTrue(cancel.waitForExistence(timeout:10),app.debugDescription)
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
}
