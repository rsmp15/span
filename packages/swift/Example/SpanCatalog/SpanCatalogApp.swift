import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene {
        WindowGroup {
            Group {
                if let id = captureArgument { RecordingRoute(componentID: id) }
                else { SpanCatalog() }
            }.modifier(CaptureThemeProof())
        }
    }
    private var captureArgument: String? {
        guard let index = CommandLine.arguments.firstIndex(of: "--span-capture"),
              CommandLine.arguments.indices.contains(index + 1) else { return nil }
        return CommandLine.arguments[index + 1]
    }
}

// Direct native detail route for actual control interactions. Presentation-only
// cases use the existing catalog search and real navigation, not this route.
private struct RecordingRoute: View {
    let componentID: String
    var body: some View {
        NavigationStack {
            Group {
                if let component = SpanComponent(rawValue: componentID) { SpanComponentExample(component) }
                else if let component = SpanMotionComponent(rawValue: componentID) { SpanMotionComponentExample(component) }
                else { Text("Invalid capture component") }
            }
        }
    }
}
/// Recording-only sidecar: observes the real SwiftUI colorScheme, renders no
/// pixels and makes no changes to the app/system appearance.
private struct CaptureThemeProof: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.task(id: scheme) {
            guard let token = ProcessInfo.processInfo.environment["SPAN_CAPTURE_THEME_TOKEN"],
                  let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
            let actual = scheme == .dark ? "dark" : "light"
            if let data = try? JSONSerialization.data(withJSONObject: ["token": token, "theme": actual]) {
                try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try? data.write(to: directory.appendingPathComponent("span-native-theme-proof.json"), options: .atomic)
            }
        }
    }
}
