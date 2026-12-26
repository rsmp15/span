import XCTest

final class MotionReferenceUITests: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: "dev.span.motionref")
    var docs: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    func write(_ name: String, _ value: [String: Any]) throws {
        try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        try JSONSerialization.data(withJSONObject: value).write(to: docs.appendingPathComponent(name), options: .atomic)
    }
    func awaitPhase(_ token: String, _ phase: String) throws {
        let url = docs.appendingPathComponent("motion-command.json")
        let deadline = Date().addingTimeInterval(90)
        while Date() < deadline {
            if let data = try? Data(contentsOf: url),
               let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               dict["token"] as? String == token,
               dict["phase"] as? String == phase { return }
            Thread.sleep(forTimeInterval: 0.08)
        }
        XCTFail("No token-specific host acknowledgment: \(phase)")
        throw NSError(domain: "MotionReference", code: 1)
    }
    func element(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }
    func record(_ id: String, target: XCUIElement, gesture: () -> Void, verify: () -> Void) throws {
        XCTAssertTrue(target.waitForExistence(timeout: 20))
        XCTAssertTrue(target.isHittable)
        let token = UUID().uuidString
        let frame = target.frame
        let screen = app.frame
        try write("motion-ready.json", [
            "id": id, "token": token,
            "boundsPoints": [frame.minX, frame.minY, frame.maxX, frame.maxY],
            "screenPoints": [screen.width, screen.height],
        ])
        try awaitPhase(token, "perform")
        gesture()
        Thread.sleep(forTimeInterval: 0.65)
        verify()
        try write("motion-done.json", ["token": token])
        try awaitPhase(token, "finished")
    }
    func testMotionCaptures() throws {
        continueAfterFailure = false
        app.launch()
        let accordion = element("motion accordion")
        let content = element("motion content visible")
        let checkbox = element("motion checkbox")
        XCTAssertTrue(accordion.waitForExistence(timeout: 30))
        XCTAssertFalse(content.exists)
        try record("accordion-expand", target: accordion, gesture: { accordion.tap() },
                   verify: { XCTAssertTrue(content.waitForExistence(timeout: 3)) })
        try record("accordion-collapse", target: accordion, gesture: { accordion.tap() },
                   verify: { XCTAssertFalse(content.exists) })
        XCTAssertTrue(checkbox.waitForExistence(timeout: 5))
        let initial = String(describing: checkbox.value)
        try record("checkbox-select", target: checkbox,
                   gesture: { checkbox.press(forDuration: 0.35) },
                   verify: { XCTAssertNotEqual(String(describing: checkbox.value), initial) })
        try record("checkbox-deselect", target: checkbox,
                   gesture: { checkbox.press(forDuration: 0.35) },
                   verify: { XCTAssertEqual(String(describing: checkbox.value), initial) })
    }
}
