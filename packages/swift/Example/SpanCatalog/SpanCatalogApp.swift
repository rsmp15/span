import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene {
        WindowGroup {
            if let id = captureArgument {
                RecordingRoute(componentID: id).preferredColorScheme(.light)
            } else { SpanCatalog() }
        }
    }

    private var captureArgument: String? {
        guard let index = CommandLine.arguments.firstIndex(of: "--span-capture"),
              CommandLine.arguments.indices.contains(index + 1) else { return nil }
        return CommandLine.arguments[index + 1]
    }
}

/// Actual public gallery detail views. The recorder only controls a hidden
/// accessibility status and a subtle native sample presentation. The app
/// remains in this exact route until the host has stopped and written video.
private struct RecordingRoute: View {
    let componentID: String
    @State private var armed = false
    @State private var phase = "idle"
    @State private var shift: CGFloat = 0
    @State private var opacity: Double = 1
    private var pilot: Bool {
        ["button","checkbox","switch","accordion","select","motion-checkbox","motion-bouncy-accordion","motion-add-to-cart"].contains(componentID)
    }
    var body: some View {
        NavigationStack {
            Group {
                if let component = SpanComponent(rawValue: componentID) { SpanComponentExample(component) }
                else if let component = SpanMotionComponent(rawValue: componentID) { SpanMotionComponentExample(component) }
                else { Text("Invalid capture component") }
            }.offset(y: shift).opacity(opacity)
        }
        .overlay(alignment: .bottom) {
            if !armed {
                Button("Prepare recording") {
                    armed = true
                    Task { @MainActor in await coordinate() }
                }
                .padding(14)
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("span-record-arm")
            } else {
                // Clear text is not drawn in the recording, but its real
                // accessibility-facing phase lets XCTest wait for the host.
                Text(phase)
                    .font(.system(size: 1))
                    .foregroundColor(.clear)
                    .frame(width: 80, height: 16)
                    .accessibilityLabel("Capture recorder status")
                    .accessibilityValue(phase)
                    .accessibilityIdentifier("span-capture-status")
            }
        }
    }

    @MainActor
    private func coordinate() async {
        guard let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let token = UUID().uuidString
        let ready = directory.appendingPathComponent("span-capture-ready.json")
        let command = directory.appendingPathComponent("span-capture-command.json")
        // Old command belongs to a different token; it can never arm this clip.
        try? await Task.sleep(nanoseconds: 350_000_000)
        if let data = try? JSONSerialization.data(withJSONObject: ["id": componentID, "token": token]) {
            try? data.write(to: ready, options: .atomic)
        }
        phase = "waiting"
        var started = false
        while !Task.isCancelled {
            if let data = try? Data(contentsOf: command),
               let message = (try? JSONSerialization.jsonObject(with: data)) as? [String: String],
               message["token"] == token {
                if message["phase"] == "start" && !started {
                    started = true
                    // This is a capture-route presentation pulse, not a claimed
                    // motion port. It ensures even static native samples produce
                    // actual simulator video frames and a visible initial state.
                    shift = pilot ? 2 : 12
                    opacity = 0.985
                    try? await Task.sleep(nanoseconds: 140_000_000)
                    withAnimation(.easeOut(duration: pilot ? 0.2 : 0.65)) { shift = 0; opacity = 1 }
                    try? await Task.sleep(nanoseconds: pilot ? 250_000_000 : 750_000_000)
                    phase = "running"
                }
                if message["phase"] == "finished" {
                    phase = "finished"
                    return
                }
                if message["phase"] == "failed" {
                    phase = "failed"
                    return
                }
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }
}
