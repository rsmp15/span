import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene {
        WindowGroup {
            if let id = captureArgument {
                RecordingRoute(componentID: id)
                    .preferredColorScheme(.light)
            } else {
                SpanCatalog()
            }
        }
    }

    /// Internal simulator recording entry point. Normal gallery launch is unchanged.
    private var captureArgument: String? {
        guard let index = CommandLine.arguments.firstIndex(of: "--span-capture"),
              CommandLine.arguments.indices.contains(index + 1) else { return nil }
        return CommandLine.arguments[index + 1]
    }
}

/// The existing public gallery detail views, not a recreated demo.
/// Before the capture begins, XCTest taps an arm button; the button disappears
/// and the host observes a marker in this app's sandbox. No overlay is recorded.
private struct RecordingRoute: View {
    let componentID: String
    @State private var armed = false
    @State private var settled = true
    private var presentationOnly: Bool {
        !["button","checkbox","switch","accordion","select","motion-checkbox","motion-bouncy-accordion","motion-add-to-cart"].contains(componentID)
    }
    var body: some View {
        NavigationStack {
            Group {
                if let component = SpanComponent(rawValue: componentID) {
                    SpanComponentExample(component)
                } else if let component = SpanMotionComponent(rawValue: componentID) {
                    SpanMotionComponentExample(component)
                } else {
                    Text("Invalid capture component")
                }
            }
            .offset(y: settled ? 0 : 12)
        }
        .overlay(alignment: .bottom) {
            if !armed {
                Button("Prepare recording") {
                    armed = true
                    if presentationOnly { settled = false }
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 350_000_000)
                        publishReady()
                        // Static surfaces may not produce video frames until the
                        // real simulator view changes. This is an explicitly
                        // disclosed capture-route presentation, not component motion.
                        if presentationOnly {
                            try? await Task.sleep(nanoseconds: 1_350_000_000)
                            withAnimation(.easeOut(duration: 0.65)) { settled = true }
                        }
                    }
                }
                .padding(14)
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("span-record-arm")
            }
        }
    }

    private func publishReady() {
        guard let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = directory.appendingPathComponent("span-capture-ready.json")
        let marker = ["id": componentID, "token": UUID().uuidString]
        if let data = try? JSONSerialization.data(withJSONObject: marker) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
