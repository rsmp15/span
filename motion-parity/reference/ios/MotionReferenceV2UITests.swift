import XCTest

final class MotionReferenceUITests: XCTestCase {
    let app = XCUIApplication(bundleIdentifier:"dev.span.motionref")
    var docs: URL { FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0] }
    let labels=["motion button","motion switch","motion slider track","motion slider thumb",
                "motion tab short","motion tab long","motion select","motion option one","motion option two"]

    func write(_ name:String,_ payload:[String:Any]) throws {
        try FileManager.default.createDirectory(at:docs,withIntermediateDirectories:true)
        try JSONSerialization.data(withJSONObject:payload).write(to:docs.appendingPathComponent(name),options:.atomic)
    }
    func waitPhase(_ token:String,_ phase:String) throws {
        let file=docs.appendingPathComponent("motion-command.json")
        let deadline=Date().addingTimeInterval(90)
        while Date()<deadline {
            if let data=try? Data(contentsOf:file),let object=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
               object["token"] as? String==token,object["phase"] as? String==phase {return}
            Thread.sleep(forTimeInterval:0.08)
        }
        XCTFail("Missing matching host phase: \(phase)")
        throw NSError(domain:"MotionReferenceV2",code:1)
    }
    func element(_ label:String)->XCUIElement {
        app.descendants(matching:.any).matching(NSPredicate(format:"label == %@",label)).firstMatch
    }
    func matchingState(_ allowed:[String],timeout:TimeInterval=12) -> String? {
        let deadline=Date().addingTimeInterval(timeout)
        while Date()<deadline {
            for label in allowed where element(label).exists {return label}
            Thread.sleep(forTimeInterval:0.1)
        }
        return nil
    }
    func actualState(_ allowed:[String],timeout:TimeInterval=12) throws -> String {
        if let matched=matchingState(allowed,timeout:timeout){return matched}
        XCTFail("Actual native state missing: \(allowed)")
        throw NSError(domain:"MotionReferenceV2",code:2)
    }
    func box(_ f:CGRect)->[Double] {[Double(f.minX),Double(f.minY),Double(f.maxX),Double(f.maxY)]}
    func related()->[String:[Double]] {
        var out:[String:[Double]] = [:]
        for label in labels {
            let e=element(label)
            if e.exists,!e.frame.isEmpty {out[label]=box(e.frame)}
        }
        return out
    }
    func record(_ id:String,_ targetLabel:String,_ kind:String,_ duration:Int,
                _ beforeAllowed:[String],_ afterAllowed:[String],dragSign:Double=0) throws {
        let before=try actualState(beforeAllowed)
        let target=element(targetLabel)
        XCTAssertTrue(target.waitForExistence(timeout:20)); XCTAssertTrue(target.isHittable)
        let frame=target.frame,screen=app.frame
        let start=CGPoint(x:frame.midX,y:frame.midY)
        var end=start
        var trackGeometry="notApplicable"
        if kind=="drag" {
            let button=element("motion button")
            XCTAssertTrue(button.exists)
            let observedSameWidth=button.frame.width
            // Actual measured fixture button uses same full logical width as
            // slider. The primitive includes hit slop; native visual thumb
            // container width28dp from the pinned CSS, not touch rectangle.
            end.x += CGFloat(dragSign)*(observedSameWidth-28)/2
            trackGeometry="observed same-row full width button; pinned 28pt visual knob; actual thumb center"
        }
        let token=UUID().uuidString
        try write("motion-ready.json",["id":id,"token":token,"boundsPoints":box(frame),
            "screenPoints":[Double(screen.width),Double(screen.height)],"appFrame":box(screen),
            "gestureStartPoints":[Double(start.x),Double(start.y)],
            "gestureEndPoints":[Double(end.x),Double(end.y)],
            "assumedVisualTrackGeometry":trackGeometry,"relatedBoundsBeforePoints":related(),
            "assertedBefore":before,"gestureKind":kind,"desiredDurationMs":duration,
            "gestureInitialPressMs":kind=="drag" ? 50 : 0,"gestureFinalHoldMs":kind=="drag" ? 50 : 0])
        try waitPhase(token,"perform")
        let invocation=Date().timeIntervalSince1970
        if kind=="hold" {target.press(forDuration:Double(duration)/1000)}
        else if kind=="drag" {
            let origin=app.coordinate(withNormalizedOffset:CGVector(dx:0,dy:0))
            let a=origin.withOffset(CGVector(dx:start.x-screen.minX,dy:start.y-screen.minY))
            let b=origin.withOffset(CGVector(dx:end.x-screen.minX,dy:end.y-screen.minY))
            let velocity=XCUIGestureVelocity(abs(end.x-start.x)/(CGFloat(duration)/1000))
            a.press(forDuration:0.05,thenDragTo:b,withVelocity:velocity,thenHoldForDuration:0.05)
        } else {target.tap()}
        let returned=Date().timeIntervalSince1970
        Thread.sleep(forTimeInterval:0.65)
        let after=matchingState(afterAllowed)
        let observed=after == nil ? app.descendants(matching:.any).allElementsBoundByIndex.map{$0.label}.filter{!$0.isEmpty} : []
        let afterValue:Any = after.map{$0 as Any} ?? NSNull()
        // A failed endpoint gets genuine native recording and screenshot
        // evidence too, but never a fabricated asserted-after state.
        try write("motion-done.json",["token":token,"assertedAfter":afterValue,"statePassed":after != nil,
            "actualVisibleNativeLabels":observed,"relatedBoundsAfterPoints":related(),
            "gestureInvokedEpoch":invocation,"gestureReturnedEpoch":returned])
        try waitPhase(token,"finished")
        if after == nil {
            XCTFail("Actual native state missing: \(afterAllowed); visible: \(observed)")
            throw NSError(domain:"MotionReferenceV2",code:2)
        }
    }
    func testMotionCaptures() throws {
        continueAfterFailure=false;app.launch()
        try record("button-press","motion button","hold",350,["Button state: Count 0"],["Button state: Count 1"])
        try record("switch-select","motion switch","hold",350,["Switch state: Off"],["Switch state: On"])
        try record("switch-deselect","motion switch","hold",350,["Switch state: On"],["Switch state: Off"])
        try record("tabs-long","motion tab long","tap",0,["Tabs state: Short"],["Tabs state: Longer label"])
        try record("tabs-short","motion tab short","tap",0,["Tabs state: Longer label"],["Tabs state: Short"])
        try record("select-open","motion select","tap",0,["Select state: Closed One"],["motion option two"])
        try record("select-choose","motion option two","tap",0,["motion option two"],["Select state: Closed Two"])
        try record("slider-increase","motion slider thumb","drag",400,["Slider state: 25"],["Slider state: 74","Slider state: 75","Slider state: 76"],dragSign:1)
        try record("slider-decrease","motion slider thumb","drag",400,["Slider state: 74","Slider state: 75","Slider state: 76"],["Slider state: 24","Slider state: 25","Slider state: 26"],dragSign:-1)
    }
}
