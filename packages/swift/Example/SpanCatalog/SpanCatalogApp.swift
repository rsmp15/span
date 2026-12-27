import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene { WindowGroup { SpanCatalog().modifier(CaptureThemeProof()) } }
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
