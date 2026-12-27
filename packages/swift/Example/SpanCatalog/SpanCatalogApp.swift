import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene {
        WindowGroup {
            if CommandLine.arguments.contains("--span-motion-parity-v2") {
                SpanMotionParityV2Fixture().preferredColorScheme(.light)
            } else if CommandLine.arguments.contains("--span-motion-parity") {
                SpanMotionParityFixture().preferredColorScheme(.light)
            } else {
                SpanCatalog().modifier(CaptureThemeProof())
            }
        }
    }
}

/// Native measurement fixture matching the upstream HeroUI Native reference
/// harness (motion-parity/reference/MotionReference.tsx at b6b96d1c).
/// Only measurement colors/labels differ from the library's example content.
/// UIKit/XCTest generates all actual gestures; no synthetic frame is rendered.
private struct SpanMotionParityFixture: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: Int?
    @State private var checked = false

    private func expanded(_ item: Int) -> Binding<Bool> {
        Binding(get: { selection == item }, set: { value in
            if value { selection = item } else if selection == item { selection = nil }
        })
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            VStack(alignment: .leading, spacing: 0) {
                Text(reduceMotion ? "Accordion · reduced motion" : "Accordion · normal motion")
                    .font(.system(size: 18)).foregroundStyle(Color(spanRGB: 0x111111))
                    .padding(.bottom, 12)
                SpanAccordionGroup {
                    SpanAccordion("Motion probe", expanded: expanded(1),
                                  titleColor: Color(spanRGB: 0x111111), accessibilityTitle: "motion accordion") {
                        Rectangle().fill(Color(spanRGB: 0xd600a6)).frame(height: 96)
                    }
                    SpanAccordionSeparator()
                    SpanAccordion("Follower", expanded: expanded(2),
                                  leading: AnyView(Rectangle().fill(Color(spanRGB: 0x00a050))
                                    .frame(width: 24, height: 12).padding(.trailing, 8)),
                                  titleColor: Color(spanRGB: 0x111111), accessibilityTitle: "motion follower") {
                        Text("Second item")
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 90)
            VStack(alignment: .leading, spacing: 20) {
                Text(reduceMotion ? "Checkbox · reduced motion" : "Checkbox · normal motion")
                    .font(.system(size: 18)).foregroundStyle(Color(spanRGB: 0x111111))
                SpanCheckbox(checked: $checked, accessibilityTitle: "motion checkbox")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 130)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .ignoresSafeArea()
    }
}

private struct SpanMotionParityV2Section<Content: View>:View {
    let title:String
    let state:String
    let content:Content
    init(_ title:String,state:String,@ViewBuilder content:()->Content) {
        self.title=title;self.state=state;self.content=content()
    }
    var body:some View {
        VStack(alignment:.leading,spacing:8) {
            HStack {
                Text(title).font(.system(size:18)).foregroundStyle(Color(spanRGB:0x111111))
                Spacer(minLength:0)
                Text(state).font(.system(size:14)).foregroundStyle(Color(spanRGB:0x111111))
                    .accessibilityLabel(title+" state: "+state).accessibilityIdentifier("motion-state-"+title.lowercased())
            }
            content
        }
    }
}

/// Native controls matching the independent pinned RN v2 reference layout:
/// 20pt horizontal padding, 90pt top padding, 24pt section gap and real
/// accessibility/state labels. Gesture recording comes from XCTest only.
private struct SpanMotionParityV2Fixture: View {
    @State private var count=0
    @State private var selected=false
    @State private var slider=25.0
    @State private var tab="Short"
    @State private var option="One"
    @State private var open=false
    var body:some View {
        ZStack(alignment:.topLeading) {
            Color.white
            VStack(alignment:.leading,spacing:24) {
                SpanMotionParityV2Section("Button",state:"Count "+String(count)) {
                    SpanButton("Press",fullWidth:true) { count+=1 }.accessibilityLabel("motion button")
                }
                SpanMotionParityV2Section("Switch",state:selected ? "On" : "Off") {
                    SpanSwitch(value:$selected,accessibilityTitle:"motion switch")
                }
                SpanMotionParityV2Section("Slider",state:String(Int(slider.rounded()))) {
                    SpanSlider(value:$slider,accessibilityTitle:"motion slider track")
                }
                SpanMotionParityV2Section("Tabs",state:tab) {
                    SpanTabs(tabs:["Short","Longer label"],selected:$tab,
                        accessibilityTitles:["Short":"motion tab short","Longer label":"motion tab long"])
                }
                SpanMotionParityV2Section("Select",state:(open ? "Open " : "Closed ")+option) {
                    SpanSelect(options:["One","Two"],selection:$option,isOpen:$open,
                        accessibilityTitle:"motion select",optionAccessibilityTitles:["One":"motion option one","Two":"motion option two"])
                }
            }.padding(.horizontal,20).padding(.top,90)
        }.ignoresSafeArea()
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
