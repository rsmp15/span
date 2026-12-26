import SwiftUI

// Native demonstration content adapted from the Apache-2.0 HeroUI Native
// example app (13a45304e1996711ab0dc15f700d24d2027a5b6a). No remote imagery
// or icon fonts: SF Symbols are native alternatives and may differ visually.
public struct SpanAccordionVariantsExample: View {
    @Environment(\.colorScheme) private var scheme
    private struct Entry: Identifiable {
        let id: Int; let title: String; let icon: String; let detail: String
    }
    private enum Variant: String, CaseIterable {
        case standard = "Default variant"
        case surface = "Surface variant"
        case multiple = "Multiple selection"
        case without = "Without separators"
        case custom = "Custom indicator"
        case entering = "Custom entering animation"
        case depth = "With depth effect"
    }
    @State private var variant = Variant.standard
    @State private var selected: Set<Int> = [2]
    @State private var depthSelected: Int? = 2
    @State private var depth = true

    public init() {}

    private let faq: [Entry] = [
        .init(id: 1, title: "How do I place an order?", icon: "bag", detail: "Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes."),
        .init(id: 2, title: "Can I modify or cancel my order?", icon: "receipt", detail: "You can change or cancel an order free of charge within two hours of placing it. After that your parcel may already be packed, so contact support and we'll help where we can."),
        .init(id: 3, title: "How much does shipping cost?", icon: "shippingbox", detail: "Standard delivery is free on orders over $50. Below that it's a flat $4.99."),
        .init(id: 4, title: "Do you ship internationally?", icon: "globe.americas", detail: "We deliver to more than 60 countries, usually within 7 to 14 business days. Any customs duties are calculated and shown at checkout before you pay.")
    ]
    private let craft: [Entry] = [
        .init(id: 1, title: "What is design engineering?", icon: "triangle", detail: "The intersection of creative vision and technical implementation - empowering you to identify interface challenges and craft solutions from scratch."),
        .init(id: 2, title: "What defines UI craftsmanship?", icon: "square.stack.3d.up", detail: "The art of building things with excellence - achieving platform mastery so you're never constrained by frameworks or tooling"),
        .init(id: 3, title: "Why is craftsmanship important?", icon: "wand.and.stars", detail: "Because it transcends mere functionality - it's about creating experiences that feel intuitive: accessible, robust and maintainable."),
        .init(id: 4, title: "Who should embrace this?", icon: "person.2", detail: "Creative coders and technical designers - individuals prepared to move beyond copy-paste solutions and evolve into builders who can create anything.")
    ]
    private func binding(_ id: Int) -> Binding<Bool> {
        Binding(get: { selected.contains(id) }, set: { expanded in
            if expanded {
                if variant == .multiple { selected.insert(id) } else { selected = [id] }
            } else { selected.remove(id) }
        })
    }
    private func choose(_ value: Variant) {
        variant = value
        selected = value == .standard ? [2] : value == .multiple ? [1,3] : []
        depthSelected = 2
        depth = true
    }
    private func icon(_ entry: Entry, palette: SpanPalette) -> AnyView {
        AnyView(Image(systemName: entry.icon).font(.system(size: 16)).foregroundStyle(palette.accent.opacity(0.8)).frame(width: 16))
    }

    @ViewBuilder private var demo: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        if variant == .depth {
            SpanSwitch("Depth", value: $depth)
            SpanDescription("Enable depth effect for the accordion")
            SpanDepthAccordionGroup(items: craft, selection: $depthSelected, depth: depth,
                                    title: { $0.title }, leading: { icon($0, palette: palette) }) { entry in
                Text(entry.detail).font(.system(size: 16)).foregroundStyle(palette.muted)
                    .frame(maxWidth: .infinity, alignment: .leading).lineSpacing(5)
            }
        } else {
            let items = Array(faq.prefix(variant == .custom ? 2 : [.multiple,.without,.entering].contains(variant) ? 3 : 4))
            let useSurface = ![Variant.standard,.without].contains(variant)
            SpanAccordionGroup(variant: useSurface ? .surface : .standard) {
                ForEach(items) { entry in
                    let effect: SpanAccordionEntryEffect = variant != .entering ? .fade
                        : entry.id == 1 ? .fadeFromRight : entry.id == 2 ? .fadeFromLeft : .zoom
                    let spring: SpanAccordionSpring = variant != .entering ? .indicator
                        : entry.id == 1 ? .customRight : entry.id == 2 ? .customLeft : .customZoom
                    SpanAccordion(entry.title, expanded: binding(entry.id), leading: icon(entry, palette: palette),
                                  indicatorStyle: variant == .custom ? .plusMinus : .chevron,
                                  entryEffect: effect, indicatorSpring: spring) {
                        Text(entry.detail).font(.system(size: 16)).foregroundStyle(palette.muted)
                            .frame(maxWidth: .infinity, alignment: .leading).lineSpacing(5)
                            .padding(.horizontal, 28)
                    }
                    if entry.id != items.last?.id && variant != .without { SpanAccordionSeparator() }
                }
            }
        }
    }
    public var body: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Menu {
                    ForEach(Variant.allCases, id: \.self) { option in
                        Button(option.rawValue) { choose(option) }
                    }
                } label: {
                    HStack {
                        Text(variant.rawValue).font(.system(size: 16, weight: .medium))
                        Spacer(); Image(systemName: "chevron.up.chevron.down").font(.caption)
                    }
                    .foregroundStyle(palette.foreground).padding(16)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 16))
                }.accessibilityIdentifier("accordion-variant-picker")
                demo.id(variant)
            }.padding(20)
        }.background(palette.background).navigationTitle("Accordion variants")
    }
}

public struct SpanCheckboxVariantsExample: View {
    @Environment(\.colorScheme) private var scheme
    private enum Variant: String, CaseIterable {
        case basic = "Basic usage", states = "States", styles = "Custom styles"
    }
    @State private var variant = Variant.basic
    @State private var newsletter = true
    @State private var marketing = false
    @State private var terms = false
    @State private var standard = true
    @State private var invalid = true
    @State private var disabled = true
    @State private var yellow = true
    @State private var indigo = true
    @State private var sun = true

    public init() {}

    private func field(_ label: String, detail: String, selected: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            SpanCheckbox(label, checked: selected, variant: .secondary)
            SpanDescription(detail).padding(.leading, 32)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var demo: some View {
        switch variant {
        case .basic:
            SpanSurface {
                VStack(alignment: .leading, spacing: 16) {
                    field("Subscribe to newsletter", detail: "Get weekly updates about new features and tips", selected: $newsletter)
                    SpanSeparator()
                    field("Marketing communications", detail: "Receive promotional emails and special offers", selected: $marketing)
                    SpanSeparator()
                    field("Accept terms and conditions", detail: "Agree to our Terms of Service and Privacy Policy", selected: $terms)
                }
            }
        case .states:
            HStack(spacing: 32) {
                VStack(spacing: 8) {
                    SpanCheckbox(checked: $standard, accessibilityTitle: "Default checkbox")
                    SpanDescription("Default")
                }
                VStack(spacing: 8) {
                    SpanCheckbox(checked: $invalid, invalid: true, accessibilityTitle: "Invalid checkbox")
                    SpanDescription("Invalid")
                }
                VStack(spacing: 8) {
                    SpanCheckbox(checked: $disabled, accessibilityTitle: "Disabled checkbox").disabled(true)
                    SpanDescription("Disabled")
                }
            }.frame(maxWidth: .infinity).padding(.vertical, 42)
        case .styles:
            VStack(spacing: 48) {
                SpanStyledCheckbox("Yellow custom check", selected: $yellow, style: .yellowCheck)
                SpanStyledCheckbox("Indigo offset check", selected: $indigo, style: .indigoOffset)
                SpanStyledCheckbox("Sun moon check", selected: $sun, style: .sunMoon)
            }.frame(maxWidth: .infinity).padding(.vertical, 36)
        }
    }
    public var body: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Menu {
                    ForEach(Variant.allCases, id: \.self) { value in Button(value.rawValue) { variant = value } }
                } label: {
                    HStack {
                        Text(variant.rawValue).font(.system(size: 16, weight: .medium))
                        Spacer(); Image(systemName: "chevron.up.chevron.down").font(.caption)
                    }.foregroundStyle(palette.foreground).padding(16)
                     .background(palette.surface, in: RoundedRectangle(cornerRadius: 16))
                }.accessibilityIdentifier("checkbox-variant-picker")
                demo
            }.padding(20)
        }.background(palette.background).navigationTitle("Checkbox variants")
    }
}
