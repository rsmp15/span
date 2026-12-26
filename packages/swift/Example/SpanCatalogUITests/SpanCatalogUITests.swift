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

    // These capture tests are only run by the dedicated recording workflow.
    // Each launch routes to the actual catalog detail; the UI test taps the arm
    // control, which disappears before the host starts recording the simulator.
    private let recordingPilot = ["button","checkbox","switch","accordion","select","motion-checkbox","motion-bouncy-accordion","motion-add-to-cart"]

    // Full capture attempts visible controls without typing/obscuring the demo.
    // Every actual performed tap is logged and included in the final manifest;
    // absent or off-screen controls remain honest initial-render-only footage.
    private let optionalRecordingActions: [String: String] = [
        "alert": "Retry",
        "bottom-sheet": "Open sheet",
        "card": "Open project",
        "close-button": "Close",
        "dialog": "Open dialog",
        "link-button": "Terms",
        "list-group": "Account",
        "menu": "Show menu",
        "popover": "Show popover",
        "portal": "Show overlay",
        "radio": "Option A",
        "radio-group": "Travel",
        "skeleton-group": "Toggle loading",
        "sub-menu": "Options",
        "tabs": "Travel",
        "tag-group": "Travel",
        "toast": "Show toast",
        "motion-agent-activity": "Next step",
        "motion-alert": "Dismiss",
        "motion-animated-badge": "Change status",
        "motion-approval-card": "Yes",
        "motion-avatar-group": "Maya Chen",
        "motion-bookmark-button": "Save",
        "motion-bottom-sheet": "Open sheet",
        "motion-button": "Save",
        "motion-card": "Review order",
        "motion-citations": "Sources (2)",
        "motion-code-block": "Copy",
        "motion-color-picker": "Pick color",
        "motion-confetti": "Celebrate",
        "motion-copy-button": "Copy",
        "motion-expandable-control": "New item",
        "motion-file-diff": "main.swift",
        "motion-follow-button": "Follow",
        "motion-image-generation": "Complete preview",
        "motion-input": "Toggle error",
        "motion-keypad": "7",
        "motion-like-button": "Like",
        "motion-lock-toggle": "Unlocked",
        "motion-menu": "Actions",
        "motion-message-scroller": "Add message",
        "motion-morphing-modal": "Open details",
        "motion-multi-select": "Build",
        "motion-mute-toggle": "Sound on",
        "motion-notification-bell": "New notification",
        "motion-number": "Increase",
        "motion-radio": "Build",
        "motion-select": "Design",
        "motion-star-rating": "4 stars",
        "motion-streaming-response": "Replay",
        "motion-swipe-deck": "Like",
        "motion-switch": "Notifications",
        "motion-tabs": "Build",
        "motion-text-animation": "Replay",
        "motion-toast": "Show toast",
        "motion-todo-list": "Build",
        "motion-tool-approval": "View details",
        "motion-tool-result": "terminal.run",
        "motion-upvote-button": "412",
        "motion-voice-orb": "Pause"
    ]

    private var recordingDirectory: URL {
        FileManager.default.urls(for:.documentDirectory,in:.userDomainMask).first!
    }

    private func writeCaptureMarker(_ name: String, id: String, token: String) throws {
        try FileManager.default.createDirectory(at:recordingDirectory,withIntermediateDirectories:true)
        let marker = try JSONSerialization.data(withJSONObject:["id":id,"token":token])
        try marker.write(to:recordingDirectory.appendingPathComponent(name),options:.atomic)
    }

    private func waitCapturePhase(_ phase: String, token: String, timeout: Double = 60) {
        let command = recordingDirectory.appendingPathComponent("span-capture-command.json")
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let data = try? Data(contentsOf:command),
               let item = (try? JSONSerialization.jsonObject(with:data)) as? [String:String],
               item["token"] == token {
                if item["phase"] == phase { return }
                if item["phase"] == "failed" { XCTFail("Host recorder failed");return }
            }
            Thread.sleep(forTimeInterval:0.1)
        }
        XCTFail("Host did not acknowledge recording phase \(phase)")
    }

    private func capture(_ id: String, _ app: XCUIApplication) throws {
        app.terminate()
        app.launchArguments = ["--span-capture", id]
        app.launch()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout: 8), id)
        // These files belong to the XCTest runner's own simulator sandbox.
        // The host only records after this test has observed the requested
        // screen; the test waits for explicit recorder and snapshot readiness.
        let token = UUID().uuidString
        try writeCaptureMarker("span-capture-ready.json",id:id,token:token)
        waitCapturePhase("perform",token:token)
        XCTAssertTrue(app.navigationBars[id].exists, "Before state is wrong screen: "+id)
        Thread.sleep(forTimeInterval:0.3)
        switch id {
        case "button":
            let button = app.buttons["sm"]
            XCTAssertTrue(button.waitForExistence(timeout: 3))
            button.tap()
            let count = app.staticTexts["interaction-count"]
            XCTAssertTrue(count.label.contains("1"))
        case "checkbox":
            let checkbox = app.buttons["Accept terms"]
            XCTAssertTrue(checkbox.exists)
            checkbox.tap()
            XCTAssertEqual(checkbox.value as? String,"Checked")
        case "switch":
            let control = app.switches["Enabled"]
            XCTAssertTrue(control.exists)
            control.tap()
            XCTAssertTrue(app.staticTexts["On"].waitForExistence(timeout:3))
        case "accordion":
            app.buttons["What is Span?"].tap()
            XCTAssertTrue(app.staticTexts["A cross-platform component system with native implementations."].waitForExistence(timeout:3))
        case "select":
            let select = app.buttons.matching(NSPredicate(format:"label CONTAINS[c] %@", "News")).firstMatch
            XCTAssertTrue(select.exists)
            select.coordinate(withNormalizedOffset:CGVector(dx:0.15,dy:0.5)).tap()
            let travel = app.buttons["Travel"]
            XCTAssertTrue(travel.waitForExistence(timeout:3))
            travel.tap()
            XCTAssertTrue(app.staticTexts["Selected: Travel"].waitForExistence(timeout:3))
        case "motion-checkbox":
            let checkbox = app.buttons["Accept terms"]
            XCTAssertTrue(checkbox.exists)
            checkbox.tap()
            XCTAssertTrue(checkbox.isSelected)
        case "motion-bouncy-accordion":
            app.buttons["What is motion?"].tap()
            XCTAssertTrue(app.staticTexts["A spring-driven native component."].waitForExistence(timeout:3))
        case "motion-add-to-cart":
            app.buttons["Add to cart"].tap()
            let qty = app.staticTexts["motion-quantity"]
            XCTAssertTrue(qty.waitForExistence(timeout:3))
            XCTAssertEqual(qty.label,"1")
        default:
            if let label = optionalRecordingActions[id] {
                let exact = app.buttons[label]
                let fallback = app.buttons.matching(NSPredicate(format:"label BEGINSWITH[c] %@", label)).firstMatch
                let button = exact.exists ? exact : fallback
                if button.exists && button.isHittable {
                    button.tap()
                    print("SPAN_CAPTURE_TAP|\(id)|\(label)")
                }
            }
        }
        // Real interaction and assertions are finished. Host must capture the
        // actual after state, stop recordVideo, and finish the file before the
        // XCTest runner is allowed to visit the next component.
        try writeCaptureMarker("span-capture-done.json",id:id,token:token)
        waitCapturePhase("finished",token:token,timeout:90)
        print("SPAN_CAPTURE_DONE|\(id)")
    }

    func testRecordPilot() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1", "Dedicated capture workflow only")
        let app = XCUIApplication()
        for id in recordingPilot { try capture(id, app) }
    }

    func testRecordAll() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1", "Dedicated capture workflow only")
        let app = XCUIApplication()
        for id in ids + motionIDs { try capture(id, app) }
    }
}
