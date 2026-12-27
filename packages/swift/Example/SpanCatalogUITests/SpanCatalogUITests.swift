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

    private func gestureEvidence(_ title:String,_ app:XCUIApplication){
        Thread.sleep(forTimeInterval:0.9)
        let a=XCTAttachment(screenshot:app.screenshot());a.name="Span-beui-"+title
        a.lifetime = .keepAlways;add(a)
    }
    private func dragAcross(_ element:XCUIElement,dx:CGFloat,dy:CGFloat,app:XCUIApplication){
        XCTAssertTrue(element.waitForExistence(timeout:5),app.debugDescription)
        if !element.isHittable {app.swipeUp()}
        let start=element.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5))
        let end=start.withOffset(CGVector(dx:dx,dy:dy))
        start.press(forDuration:0.05,thenDragTo:end,withVelocity:.slow,thenHoldForDuration:0)
        Thread.sleep(forTimeInterval:0.45)
    }

    func testBeUIMotionCardAndLiveReorder(){
        let app=XCUIApplication();app.launch()
        open("motion-card",app)
        let card=app.buttons["Review order"]
        XCTAssertTrue(card.waitForExistence(timeout:5),app.debugDescription)
        card.tap()
        XCTAssertTrue(card.isSelected)
        XCTAssertEqual(app.staticTexts["motion-card-state"].label,"Selected")
        gestureEvidence("card-selection",app);card.tap()
        XCTAssertFalse(card.isSelected);back(app)

        open("motion-sortable-stack",app)
        XCTAssertEqual(app.staticTexts["motion-sort-order"].label,"Order: Design, Build, Review")
        let grip=app.descendants(matching:.any).matching(identifier:"Drag handle Design").firstMatch
        dragAcross(grip,dx:0,dy:130,app:app)
        XCTAssertEqual(app.staticTexts["motion-sort-order"].label,"Order: Build, Review, Design")
        gestureEvidence("sortable-reordered",app)
        app.buttons["Undo"].tap()
        XCTAssertEqual(app.staticTexts["motion-sort-order"].label,"Order: Design, Build, Review")
        gestureEvidence("sortable-undo",app)
    }

    func testBeUIRealSwipeDecisionsAndContextualActions(){
        let app=XCUIApplication();app.launch()
        open("motion-swipe-deck",app)
        let first=app.descendants(matching:.any).matching(identifier:"Design").firstMatch
        dragAcross(first,dx:145,dy:25,app:app)
        XCTAssertEqual(app.staticTexts["motion-deck-decision"].label,"Liked Design")
        gestureEvidence("deck-liked",app)
        let undo=app.buttons["Undo"];if !undo.isHittable {app.swipeUp()};undo.tap()
        XCTAssertEqual(app.staticTexts["motion-deck-decision"].label,"Restored Design")
        gestureEvidence("deck-restored",app)
        let restored=app.descendants(matching:.any).matching(identifier:"Design").firstMatch
        dragAcross(restored,dx:-145,dy:14,app:app)
        XCTAssertEqual(app.staticTexts["motion-deck-decision"].label,"Passed Design")
        gestureEvidence("deck-passed",app);back(app)

        open("motion-swipeable-list",app)
        let design=app.staticTexts["Design"]
        dragAcross(design,dx:70,dy:0,app:app)
        let favorite=app.buttons["Favorite Design"]
        XCTAssertTrue(favorite.waitForExistence(timeout:5),app.debugDescription)
        favorite.tap()
        XCTAssertEqual(app.staticTexts["motion-list-action"].label,"Favorite Design · Tap")
        XCTAssertEqual(app.staticTexts["motion-list-rows"].label,"Rows: 3")
        let build=app.staticTexts["Build"]
        XCTAssertTrue(build.waitForExistence(timeout:5))
        let start=app.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:app.frame.width*0.85,dy:build.frame.midY))
        let finish=app.coordinate(withNormalizedOffset:.zero).withOffset(CGVector(dx:app.frame.width*0.15,dy:build.frame.midY))
        start.press(forDuration:0.05,thenDragTo:finish,withVelocity:.slow,thenHoldForDuration:0)
        XCTAssertEqual(app.staticTexts["motion-list-action"].label,"Delete Build · Full swipe")
        let deadline=Date().addingTimeInterval(3)
        while Date()<deadline && app.staticTexts["motion-list-rows"].label != "Rows: 2" {Thread.sleep(forTimeInterval:0.1)}
        XCTAssertEqual(app.staticTexts["motion-list-rows"].label,"Rows: 2")
        gestureEvidence("swipe-list-full-action",app)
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

            case "motion-card":
                let card=app.buttons["Review order"],state=app.staticTexts["motion-card-state"]
                XCTAssertTrue(card.waitForExistence(timeout:5));XCTAssertFalse(card.isSelected);XCTAssertEqual(state.label,"Not selected")
                try record(id,app:app,target:card,themeToken:themeToken,before:state.label) {
                    card.tap();XCTAssertTrue(card.isSelected);XCTAssertEqual(state.label,"Selected");return state.label
                }
            case "motion-swipe-deck":
                let card=app.descendants(matching:.any).matching(identifier:"Design").firstMatch
                XCTAssertTrue(card.waitForExistence(timeout:5));if !card.isHittable {app.swipeUp()}
                let state=app.staticTexts["motion-deck-decision"];XCTAssertEqual(state.label,"No decision")
                let start=CGPoint(x:card.frame.midX,y:card.frame.midY),finish=CGPoint(x:start.x+145,y:start.y+25)
                try record(id,app:app,target:card,themeToken:themeToken,before:state.label,gestureStart:start,gestureEnd:finish) {
                    coord(start,app:app).press(forDuration:0.05,thenDragTo:coord(finish,app:app),withVelocity:.slow,thenHoldForDuration:0)
                    XCTAssertEqual(state.label,"Liked Design");return state.label
                }
            case "motion-sortable-stack":
                let state=app.staticTexts["motion-sort-order"]
                XCTAssertEqual(state.label,"Order: Design, Build, Review")
                let grip=app.descendants(matching:.any).matching(identifier:"Drag handle Design").firstMatch
                XCTAssertTrue(grip.waitForExistence(timeout:5));if !grip.isHittable {app.swipeUp()}
                let start=CGPoint(x:grip.frame.midX,y:grip.frame.midY),finish=CGPoint(x:start.x,y:start.y+130)
                try record(id,app:app,target:grip,themeToken:themeToken,before:state.label,gestureStart:start,gestureEnd:finish) {
                    coord(start,app:app).press(forDuration:0.05,thenDragTo:coord(finish,app:app),withVelocity:.slow,thenHoldForDuration:0)
                    XCTAssertEqual(state.label,"Order: Build, Review, Design");return state.label
                }
            case "motion-swipeable-list":
                let build=app.staticTexts["Build"],state=app.staticTexts["motion-list-action"],rows=app.staticTexts["motion-list-rows"]
                XCTAssertTrue(build.waitForExistence(timeout:5));XCTAssertEqual(rows.label,"Rows: 3")
                let start=CGPoint(x:app.frame.minX+app.frame.width*0.85,y:build.frame.midY)
                let finish=CGPoint(x:app.frame.minX+app.frame.width*0.15,y:build.frame.midY)
                try record(id,app:app,target:build,themeToken:themeToken,before:"Rows: 3; "+state.label,gestureStart:start,gestureEnd:finish) {
                    coord(start,app:app).press(forDuration:0.05,thenDragTo:coord(finish,app:app),withVelocity:.slow,thenHoldForDuration:0)
                    XCTAssertEqual(state.label,"Delete Build · Full swipe")
                    let deadline=Date().addingTimeInterval(3)
                    while Date()<deadline && rows.label != "Rows: 2" {Thread.sleep(forTimeInterval:0.1)}
                    XCTAssertEqual(rows.label,"Rows: 2");return rows.label+"; "+state.label
                }
            default: XCTFail("Unexpected source family: "+id)
            }
        }
    }
}
