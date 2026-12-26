import SwiftUI

/// Shared cross-platform IDs. iOS uses actual system Liquid Glass; the
/// runtime label explicitly distinguishes older OS / SDK fallback.
public enum SpanGlassComponent: String, CaseIterable, Identifiable {
    case button = "glass-button"
    case toolbar = "glass-toolbar"
    case tabBar = "glass-tab-bar"
    case navigationBar = "glass-navigation-bar"
    case morphingControls = "glass-morphing-controls"
    case sheet = "glass-sheet"
    case searchBar = "glass-search-bar"
    case segmentedControl = "glass-segmented-control"
    case slider = "glass-slider"
    case `switch` = "glass-switch"
    case menu = "glass-menu"
    case card = "glass-card"
    public var id: String { rawValue }
}

public struct SpanGlassComponentExample: View {
    @Environment(\.colorScheme) private var scheme
    let component: SpanGlassComponent
    @State private var count = 0
    @State private var selectedTab = "Home"
    @State private var selectedSegment = "Day"
    @State private var expanded = false
    @State private var presented = false
    @State private var query = ""
    @State private var sliding = 0.35
    @State private var switched = false
    private let names = ["Ocean", "Mountains", "Forest", "City", "Desert"]
    public init(_ component: SpanGlassComponent) { self.component = component }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SpanText(component.rawValue, type: .h2)
                SpanDescription(SpanGlassRuntime.rendererLabel).accessibilityIdentifier("glass-renderer")
                examples
                SpanText("Interaction count: " + String(count), type: .bodySm, muted: true)
                    .accessibilityIdentifier("interaction-count")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        .background(SpanPalette(dark: scheme == .dark).background)
    }

    @ViewBuilder public var body: some View {
        if component == .navigationBar {
            // Actual system navigation/bar mounted on the already active
            // catalog stack, rather than embedding a competing stack in a
            // scrollable path destination.
            SpanGlassNavigationBar(component.rawValue, usesExistingNavigationStack: true) {
                page
            } toolbar: {
                ToolbarItem(placement: .primaryAction) {
                    Button { count += 1 } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add navigation")
                }
            }
        } else if component == .searchBar {
            SpanGlassSearchBar(text: $query, title: component.rawValue, prompt: "Find a place",
                               usesExistingNavigationStack: true) { page }
        } else {
            page.navigationTitle(component.rawValue)
        }
    }

    private var glassBackdrop: some View {
        LinearGradient(colors: [
            Color(red: 0.10, green: 0.42, blue: 0.75),
            Color(red: 0.35, green: 0.75, blue: 0.86),
            Color(red: 0.99, green: 0.72, blue: 0.42)
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    @ViewBuilder private var examples: some View {
        switch component {
        case .button:
            ZStack {
                glassBackdrop
                VStack(spacing: 14) {
                    SpanGlassButton("Regular glass action") { count += 1 }
                    SpanGlassButton("Prominent glass action", prominent: true, tint: .blue) { count += 1 }
                    SpanGlassButton("Disabled glass action") { count += 1 }.disabled(true)
                }
                .padding(16)
            }
            .frame(height: 210).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

        case .toolbar:
            ZStack {
                glassBackdrop
                VStack {
                    Spacer()
                    SpanGlassToolbar {
                        SpanGlassButton(action: { count += 1 }) { Image(systemName: "square.and.arrow.up") }
                            .accessibilityLabel("Share action")
                        SpanGlassButton(action: { count += 1 }) { Image(systemName: "heart") }
                            .accessibilityLabel("Favorite action")
                        SpanGlassButton(prominent: true, tint: .blue, action: { count += 1 }) {
                            Image(systemName: "plus")
                        }.accessibilityLabel("Add action")
                    }
                }.padding(12)
            }.frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

        case .tabBar:
            SpanGlassTabBar(selection: $selectedTab) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Home content").font(.headline)
                        ForEach(1...12, id: \.self) { i in
                            SpanLiquidGlassCard { Text("Item " + String(i)) }
                        }
                    }.padding(16)
                }.tabItem { Label("Home", systemImage: "house") }.tag("Home")
                VStack { Text("Saved content"); Spacer() }.padding()
                    .tabItem { Label("Saved", systemImage: "bookmark") }.tag("Saved")
                VStack { Text("Profile content"); Spacer() }.padding()
                    .tabItem { Label("Profile", systemImage: "person") }.tag("Profile")
            }
            .frame(height: 310)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            Text("Selected: " + selectedTab).accessibilityIdentifier("glass-tab-selection")

        case .navigationBar:
            SpanLiquidGlassCard {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Native navigation and toolbar").font(.headline)
                    Text("Use the system action in the navigation bar or push the next screen.")
                    NavigationLink("Open details") {
                        Text("Navigation details").navigationTitle("Details")
                    }
                }
            }

        case .morphingControls:
            ZStack {
                glassBackdrop
                SpanGlassMorphingControls(expanded: $expanded, action: { count += 1 })
                    .padding(16)
            }
            .frame(height: 180).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            Text(expanded ? "Expanded" : "Collapsed").accessibilityIdentifier("glass-morph-state")

        case .sheet:
            SpanGlassSheet(presented: $presented) {
                SpanGlassButton("Open native sheet", prominent: true) { presented = true }
            } content: {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Native glass sheet").font(.title2.bold())
                    Text("System partial-height presentation.")
                    SpanGlassButton("Done", prominent: true) { presented = false; count += 1 }
                    Spacer(minLength: 0)
                }.padding(24)
            }

        case .searchBar:
            SpanLiquidGlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(names.filter { query.isEmpty || $0.localizedCaseInsensitiveContains(query) }, id: \.self) { name in
                        Text(name).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

        case .segmentedControl:
            SpanGlassSegmentedControl(options: ["Day", "Week", "Month"], selection: $selectedSegment)
            Text("Selected: " + selectedSegment).accessibilityIdentifier("glass-segment-selection")

        case .slider:
            SpanGlassSlider(value: $sliding).accessibilityLabel("Glass level")
            Text("Level: " + String(Int((sliding * 100).rounded())))
                .accessibilityIdentifier("glass-slider-value")

        case .switch:
            SpanGlassSwitch("Glass notifications", selected: $switched)
            Text(switched ? "On" : "Off").accessibilityIdentifier("glass-switch-value")

        case .menu:
            SpanGlassMenu {
                Button("Save") { count += 1 }
                Button("Share") { count += 1 }
                Button("Remove", role: .destructive) { count += 1 }
            } label: {
                Label("Open glass menu", systemImage: "ellipsis.circle")
            }
            .accessibilityLabel("Open glass menu")

        case .card:
            ZStack {
                glassBackdrop
                SpanLiquidGlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Weekend escape").font(.title3.bold())
                        Text("Explore a new place.")
                        SpanGlassButton("Explore", prominent: true, tint: .blue) { count += 1 }
                    }
                }.padding(16)
            }
            .frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}
