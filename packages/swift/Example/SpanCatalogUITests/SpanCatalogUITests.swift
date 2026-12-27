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

    private func selectNativeVariant(_ label: String, picker: String, app: XCUIApplication) {
        let button = app.buttons[picker]
        XCTAssertTrue(button.waitForExistence(timeout: 8), app.debugDescription)
        button.tap()
        let target = app.buttons[label]
        XCTAssertTrue(target.waitForExistence(timeout: 5), app.debugDescription)
        target.tap()
        XCTAssertTrue(button.waitForExistence(timeout: 5))
    }

    private func keepNativeVariantScreenshot(_ label: String, app: XCUIApplication) {
        // Accessibility selection updates at touch release, before the
        // actual source-delayed visual entry/exit settles. Capture the final
        // native face rather than accidentally labeling an in-flight frame.
        Thread.sleep(forTimeInterval: 0.8)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = label
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testAccordionReferenceVariantsActualInteraction() {
        let app = XCUIApplication()
        app.launch()
        open("accordion", app)
        let variants = app.buttons["accordion-all-variants"]
        XCTAssertTrue(variants.waitForExistence(timeout: 5))
        variants.tap()
        let picker = "accordion-variant-picker"
        let first = app.buttons["How do I place an order?"]
        let second = app.buttons["Can I modify or cancel my order?"]
        XCTAssertTrue(first.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(second.value as? String, "Expanded")
        first.tap()
        XCTAssertEqual(first.value as? String, "Expanded")
        XCTAssertEqual(second.value as? String, "Collapsed")
        keepNativeVariantScreenshot("accordion-default", app: app)

        for name in ["Surface variant", "Without separators", "Custom indicator", "Custom entering animation"] {
            selectNativeVariant(name, picker: picker, app: app)
            XCTAssertTrue(first.waitForExistence(timeout: 5), app.debugDescription)
            XCTAssertEqual(first.value as? String, "Collapsed")
            first.tap()
            XCTAssertEqual(first.value as? String, "Expanded")
            keepNativeVariantScreenshot("accordion-" + name, app: app)
            let answer = app.staticTexts["Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes."]
            XCTAssertTrue(answer.waitForExistence(timeout: 5), name+" expanded content not presented")
            XCTAssertTrue(answer.isHittable, name+" expanded content not visible")
            first.tap()
            XCTAssertEqual(first.value as? String, "Collapsed")
        }
        selectNativeVariant("Multiple selection", picker: picker, app: app)
        XCTAssertEqual(first.value as? String, "Expanded")
        second.tap()
        XCTAssertEqual(first.value as? String, "Expanded")
        XCTAssertEqual(second.value as? String, "Expanded")
        keepNativeVariantScreenshot("accordion-multiple", app: app)

        selectNativeVariant("With depth effect", picker: picker, app: app)
        let depthFirst = app.buttons["What is design engineering?"]
        let depthSecond = app.buttons["What defines UI craftsmanship?"]
        XCTAssertTrue(depthFirst.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertEqual(depthSecond.value as? String, "Expanded")
        depthFirst.tap()
        XCTAssertEqual(depthFirst.value as? String, "Expanded")
        XCTAssertEqual(depthSecond.value as? String, "Collapsed")
        keepNativeVariantScreenshot("accordion-depth", app: app)
        let depthControl = app.switches["Depth"]
        XCTAssertTrue(depthControl.waitForExistence(timeout: 5))
        depthControl.tap()
        XCTAssertEqual(depthControl.value as? String, "0")
        keepNativeVariantScreenshot("accordion-depth-disabled", app: app)
    }

    func testCheckboxReferenceVariantsActualInteraction() {
        let app = XCUIApplication()
        app.launch()
        open("checkbox", app)
        let variants = app.buttons["checkbox-all-variants"]
        XCTAssertTrue(variants.waitForExistence(timeout: 5))
        variants.tap()
        let picker = "checkbox-variant-picker"
        let newsletter = app.buttons["Subscribe to newsletter"]
        let marketing = app.buttons["Marketing communications"]
        XCTAssertTrue(newsletter.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(newsletter.value as? String, "Checked")
        XCTAssertEqual(marketing.value as? String, "Unchecked")
        marketing.tap()
        XCTAssertEqual(marketing.value as? String, "Checked")
        XCTAssertEqual(newsletter.value as? String, "Checked")
        keepNativeVariantScreenshot("checkbox-basic", app: app)
        selectNativeVariant("States", picker: picker, app: app)
        let disabled = app.buttons["Disabled checkbox"]
        XCTAssertTrue(disabled.waitForExistence(timeout: 5))
        XCTAssertFalse(disabled.isEnabled)
        let invalid = app.buttons["Invalid checkbox"]
        invalid.tap()
        XCTAssertEqual(invalid.value as? String, "Unchecked")
        keepNativeVariantScreenshot("checkbox-states", app: app)
        selectNativeVariant("Custom styles", picker: picker, app: app)
        for label in ["Yellow custom check", "Indigo offset check", "Sun moon check"] {
            let checkbox = app.buttons[label]
            XCTAssertTrue(checkbox.waitForExistence(timeout: 5), app.debugDescription)
            XCTAssertEqual(checkbox.value as? String, "Checked")
            checkbox.tap()
            XCTAssertEqual(checkbox.value as? String, "Unchecked")
        }
        keepNativeVariantScreenshot("checkbox-custom-unchecked", app: app)
        app.buttons["Yellow custom check"].tap()
        app.buttons["Indigo offset check"].tap()
        app.buttons["Sun moon check"].tap()
        XCTAssertEqual(app.buttons["Sun moon check"].value as? String, "Checked")
        keepNativeVariantScreenshot("checkbox-custom-checked", app: app)
    }
}

/// Source-specific real native family recording; no fixture appearance override,
/// synthetic route presentation, cadence marker, or component implementation change.
final class SpanDualSourceUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }
    private func open(_ id: String, _ app: XCUIApplication, themeToken: String) {
        app.launchArguments=[]
        app.launchEnvironment["SPAN_CAPTURE_THEME_TOKEN"]=themeToken
        app.launch()
        let search=app.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout:8))
        search.tap(); search.typeText(id)
        let row=app.buttons["catalog-"+id]
        XCTAssertTrue(row.waitForExistence(timeout:8),id)
        if !row.isHittable {app.swipeUp()}
        XCTAssertTrue(row.isHittable,app.debugDescription); row.tap()
        XCTAssertTrue(app.navigationBars[id].waitForExistence(timeout:8),app.debugDescription)
    }
    private func record(_ id:String, app:XCUIApplication, target:XCUIElement,
                        themeToken:String, before:String, gestureStart:CGPoint?=nil,
                        gestureEnd:CGPoint?=nil, perform:()->String) throws {
        XCTAssertTrue(target.waitForExistence(timeout:8),app.debugDescription)
        XCTAssertTrue(target.isHittable,app.debugDescription)
        let token=UUID().uuidString
        let directory=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        func rect(_ frame:CGRect)->[String:Double] {
            ["x":Double(frame.minX),"y":Double(frame.minY),"width":Double(frame.width),"height":Double(frame.height)]
        }
        func point(_ p:CGPoint)->[String:Double] { ["x":Double(p.x),"y":Double(p.y)] }
        func publish(_ name:String,_ payload:[String:Any]) throws {
            try JSONSerialization.data(withJSONObject:payload).write(to:directory.appendingPathComponent(name),options:.atomic)
        }
        func wait(_ phase:String) throws {
            let end=Date().addingTimeInterval(90)
            while Date()<end {
                if let data=try? Data(contentsOf:directory.appendingPathComponent("span-capture-command.json")),
                   let value=(try? JSONSerialization.jsonObject(with:data)) as? [String:String],
                   value["token"]==token {
                    if value["phase"]==phase { return }
                    if value["phase"]=="failed" { XCTFail("Native host recording failed"); throw NSError(domain:"SpanDualSource",code:1) }
                }
                Thread.sleep(forTimeInterval:0.08)
            }
            XCTFail("Missing native recording acknowledgement");throw NSError(domain:"SpanDualSource",code:2)
        }
        Thread.sleep(forTimeInterval:0.8)
        let center=CGPoint(x:target.frame.midX,y:target.frame.midY)
        try publish("span-capture-ready.json",["id":id,"token":token,"themeProbeToken":themeToken,
            "assertionScope":"nativeStateAsserted","actualBefore":before,
            "targetLabel":target.label,"appFrame":rect(app.frame),"targetFrame":rect(target.frame),
            "gestureStart":point(gestureStart ?? center),"gestureEnd":point(gestureEnd ?? center)])
        try wait("perform")
        let invoked=Date().timeIntervalSince1970
        let after=perform()
        Thread.sleep(forTimeInterval:0.8)
        try publish("span-capture-done.json",["id":id,"token":token,"actualBefore":before,
            "actualAfter":after,"gestureInvokedEpoch":invoked,"assertionScope":"nativeStateAsserted"])
        try wait("finished")
        print("SPAN_CAPTURE_DONE|" + id)
    }
    private func coord(_ p:CGPoint, app:XCUIApplication)->XCUICoordinate {
        app.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:p.x-app.frame.minX,dy:p.y-app.frame.minY))
    }
    func testRecordVerifiedSourceFamilies() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"]=="1","Dedicated native recording workflow only")
        let requested=(ProcessInfo.processInfo.environment["SPAN_RECORD_COMPONENTS"] ?? "").split(separator:",").map(String.init)
        XCTAssertFalse(requested.isEmpty)
        XCTAssertEqual(Set(requested).count,requested.count)
        let app=XCUIApplication()
        for id in requested {
            let themeToken=UUID().uuidString
            open(id,app,themeToken:themeToken)
            defer {app.terminate()}
            switch id {

            case "accordion":
                let variants=app.buttons["accordion-all-variants"]
                XCTAssertTrue(variants.waitForExistence(timeout:5));variants.tap()
                let first=app.buttons["How do I place an order?"]
                let second=app.buttons["Can I modify or cancel my order?"]
                XCTAssertTrue(first.waitForExistence(timeout:8));XCTAssertEqual(second.value as? String,"Expanded")
                XCTAssertEqual(first.value as? String,"Collapsed")
                try record(id,app:app,target:first,themeToken:themeToken,before:"Default variant: first collapsed, second expanded") {
                    first.tap();XCTAssertEqual(first.value as? String,"Expanded");XCTAssertEqual(second.value as? String,"Collapsed")
                    let answer=app.staticTexts["Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes."]
                    XCTAssertTrue(answer.waitForExistence(timeout:5));XCTAssertTrue(answer.isHittable)
                    return "First expanded, second collapsed; actual FAQ content visible"
                }
            case "checkbox":
                let variants=app.buttons["checkbox-all-variants"]
                XCTAssertTrue(variants.waitForExistence(timeout:5));variants.tap()
                let newsletter=app.buttons["Subscribe to newsletter"],marketing=app.buttons["Marketing communications"]
                XCTAssertTrue(newsletter.waitForExistence(timeout:8));XCTAssertEqual(newsletter.value as? String,"Checked")
                XCTAssertEqual(marketing.value as? String,"Unchecked")
                try record(id,app:app,target:marketing,themeToken:themeToken,before:"Newsletter checked; marketing unchecked") {
                    marketing.tap();XCTAssertEqual(marketing.value as? String,"Checked");XCTAssertEqual(newsletter.value as? String,"Checked")
                    return "Newsletter and marketing checked"
                }
            default: XCTFail("Unexpected source family: "+id)
            }
        }
    }
}
