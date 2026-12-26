import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene {
        WindowGroup {
            if let id = captureArgument { RecordingRoute(componentID: id).preferredColorScheme(.light) }
            else { SpanCatalog() }
        }
    }
    private var captureArgument: String? {
        guard let index = CommandLine.arguments.firstIndex(of: "--span-capture"),
              CommandLine.arguments.indices.contains(index + 1) else { return nil }
        return CommandLine.arguments[index + 1]
    }
}

/// Actual gallery component view. The recording-only host can ask this
/// wrapper to settle its presentation so even a static component emits actual
/// simulator frames. No fabricated component state, accessibility overlay, or
/// recorder button appears in footage.
private struct RecordingRoute: View {
    let componentID: String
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
            }.offset(y:shift).opacity(opacity)
        }.task { await presentOnRequest() }
    }

    @MainActor
    private func presentOnRequest() async {
        guard let directory = FileManager.default.urls(for:.documentDirectory,in:.userDomainMask).first else { return }
        let command = directory.appendingPathComponent("span-capture-present.json")
        let response = directory.appendingPathComponent("span-capture-presented.json")
        // The host clears a stale command before launch and validates a fresh
        // token on the response. Stop after this one actual presentation.
        while !Task.isCancelled {
            if let data = try? Data(contentsOf:command),
               let message = (try? JSONSerialization.jsonObject(with:data)) as? [String:String],
               message["id"] == componentID, let token = message["token"] {
                shift = pilot ? 2 : 12
                opacity = 0.985
                try? await Task.sleep(nanoseconds:140_000_000)
                withAnimation(.easeOut(duration:pilot ? 0.2 : 0.65)) { shift=0;opacity=1 }
                try? await Task.sleep(nanoseconds:pilot ? 300_000_000 : 800_000_000)
                if let ready = try? JSONSerialization.data(withJSONObject:["id":componentID,"token":token]) {
                    try? ready.write(to:response,options:.atomic)
                }
                try? FileManager.default.removeItem(at:command)
                return
            }
            try? await Task.sleep(nanoseconds:100_000_000)
        }
    }
}
