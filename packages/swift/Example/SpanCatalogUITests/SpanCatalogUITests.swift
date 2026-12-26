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

    func testMotionParityV2Recording() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPAN_RECORDING_ENABLED"] == "1",
                         "Dedicated native motion v2 workflow only")
        let app=XCUIApplication()
        app.launchArguments=["--span-motion-parity-v2"]
        app.launch()
        let button=app.buttons["motion button"]
        let toggle=app.switches["motion switch"]
        let track=app.sliders["motion slider track"]
        let short=app.buttons["motion tab short"], long=app.buttons["motion tab long"]
        let select=app.buttons["motion select"], optionTwo=app.buttons["motion option two"]
        XCTAssertTrue(button.waitForExistence(timeout:12),app.debugDescription)
        XCTAssertTrue(toggle.exists,app.debugDescription); XCTAssertTrue(track.exists,app.debugDescription)
        XCTAssertTrue(short.exists); XCTAssertTrue(long.exists); XCTAssertTrue(select.exists)
        typealias Plan = (id:String,target:XCUIElement,section:String,phase:String,before:[String],after:[String],hold:Double)
        let plan:[Plan]=[
            ("button-press",button,"button","hold",["Button state: Count 0"],["Button state: Count 1"],0.35),
            ("switch-select",toggle,"switch","hold",["Switch state: Off"],["Switch state: On"],0.35),
            ("switch-deselect",toggle,"switch","hold",["Switch state: On"],["Switch state: Off"],0.35),
            ("slider-increase",track,"slider","drag",["Slider state: 25"],["Slider state: 74","Slider state: 75","Slider state: 76"],0),
            ("slider-decrease",track,"slider","drag",["Slider state: 74","Slider state: 75","Slider state: 76"],["Slider state: 24","Slider state: 25","Slider state: 26"],0),
            ("tabs-long",long,"tabs","tap",["Tabs state: Short"],["Tabs state: Longer label"],0),
            ("tabs-short",short,"tabs","tap",["Tabs state: Longer label"],["Tabs state: Short"],0),
            ("select-open",select,"select","tap",["Select state: Closed One"],["motion option two"],0),
            ("select-choose",optionTwo,"select","tap",["motion option two"],["Select state: Closed Two"],0),
        ]
        func nativeState(_ allowed:[String], section:String)->String {
            if allowed.contains("motion option two") && optionTwo.exists { return optionTwo.label }
            let state=app.staticTexts["motion-state-"+section]
            return state.exists ? state.label : "Missing actual state label"
        }
        func awaitState(_ allowed:[String],section:String)->String {
            let deadline=Date().addingTimeInterval(5)
            repeat {
                let value=nativeState(allowed,section:section)
                if allowed.contains(value) {return value}
                Thread.sleep(forTimeInterval:0.1)
            } while Date()<deadline
            return nativeState(allowed,section:section)
        }
        func sliderValue(_ state:String)->Double? { Double(state.split(separator:" ").last ?? "") }
        func thumbFrame(value:Double)->CGRect {
            let frame=track.frame,width:CGFloat=28
            return CGRect(x:frame.minX+CGFloat(value/100)*(frame.width-width),y:frame.midY-10,width:width,height:20)
        }
        func screenCoordinate(_ point:CGPoint)->XCUICoordinate {
            app.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:point.x-app.frame.minX,dy:point.y-app.frame.minY))
        }

        for casePlan in plan {
            let before=awaitState(casePlan.before,section:casePlan.section)
            XCTAssertTrue(casePlan.before.contains(before),casePlan.id+" unexpected actual before: "+before)
            XCTAssertTrue(casePlan.target.isHittable,casePlan.id+" "+app.debugDescription)
            let startFrame=casePlan.phase=="drag" ? thumbFrame(value:sliderValue(before) ?? 25) : casePlan.target.frame
            let start=CGPoint(x:startFrame.midX,y:startFrame.midY)
            let finish=casePlan.phase=="drag" ? CGPoint(x:start.x+(track.frame.width-28)*(casePlan.id=="slider-increase" ? 0.5 : -0.5),y:start.y) : start
            let token=UUID().uuidString
            try motionMarker("span-motion-ready.json",payload:[
                "id":casePlan.id,"token":token,"appFrame":motionRect(app.frame),
                "targetFrame":motionRect(startFrame),
                "trackFrame":casePlan.phase=="drag" ? motionRect(track.frame) : [:],
                "gestureStart":["x":Double(start.x),"y":Double(start.y)],
                "gestureEnd":["x":Double(finish.x),"y":Double(finish.y)],
                "expectedBefore":before,"expectedAfterAny":casePlan.after,
            ])
            try waitMotionPhase("perform",token:token)
            Thread.sleep(forTimeInterval:0.3)
            let invoked=Date().timeIntervalSince1970
            print("SPAN_MOTION_GESTURE_START|\(casePlan.id)|\(invoked)")
            if casePlan.phase=="drag" {
                let velocity=XCUIGestureVelocity(abs(finish.x-start.x)/0.4)
                screenCoordinate(start).press(forDuration:0.05,thenDragTo:screenCoordinate(finish),
                    withVelocity:velocity,thenHoldForDuration:0)
            } else if casePlan.hold>0 {
                casePlan.target.press(forDuration:casePlan.hold)
            } else {
                casePlan.target.tap()
            }
            print("SPAN_MOTION_GESTURE_DONE|\(casePlan.id)|\(Date().timeIntervalSince1970)")
            let after=awaitState(casePlan.after,section:casePlan.section)
            XCTAssertTrue(casePlan.after.contains(after),casePlan.id+" unexpected actual after: "+after)
            Thread.sleep(forTimeInterval:0.65)
            let finalFrame=casePlan.phase=="drag" ? thumbFrame(value:sliderValue(after) ?? 25)
                : casePlan.id=="select-choose" ? select.frame : casePlan.id=="select-open" ? optionTwo.frame : casePlan.target.frame
            try motionMarker("span-motion-done.json",payload:[
                "id":casePlan.id,"token":token,"actualBefore":before,"actualAfter":after,
                "targetFrameAfter":motionRect(finalFrame),"targetAfterKind":casePlan.id=="select-open" ? "option two" : casePlan.id=="select-choose" ? "select trigger" : "same control","gestureInvokedEpoch":invoked,
            ])
            try waitMotionPhase("finished",token:token)
        }
    }
}
