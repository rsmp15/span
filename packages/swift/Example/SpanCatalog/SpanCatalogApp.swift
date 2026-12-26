import SwiftUI
import SpanUI

@main
struct SpanCatalogApp: App {
    var body: some Scene {
        WindowGroup {
            if CommandLine.arguments.contains("--span-motion-parity") {
                SpanMotionParityFixture().preferredColorScheme(.light)
            } else {
                SpanCatalog()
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
        .overlay(alignment: .bottomTrailing) {
            SpanCaptureCadenceWitness().padding(.trailing,8).padding(.bottom,8)
        }
        .ignoresSafeArea()
    }
}

/// Measurement-only native cadence witness outside all component ROIs, not
/// part of the library/example and never used for published gallery previews.
/// It keeps the simulator compositor updating while native SwiftUI animations
/// occur. Each 60Hz native TimelineView tick changes binary cells; original
/// video PTS remain untouched and the comparator excludes the witness entirely.
private struct SpanCaptureCadenceWitness: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/60.0)) { context in
            let tick=Int(context.date.timeIntervalSinceReferenceDate*60) & 15
            VStack(spacing:0) {
                ForEach(0..<2,id:\.self) { row in
                    HStack(spacing:0) {
                        ForEach(0..<2,id:\.self) { column in
                            Rectangle().fill((tick & (1 << (row*2+column))) != 0 ? Color.black : .white)
                                .frame(width:4,height:4)
                        }
                    }
                }
            }
        }.frame(width:8,height:8)
         .accessibilityHidden(true).allowsHitTesting(false)
    }
}
