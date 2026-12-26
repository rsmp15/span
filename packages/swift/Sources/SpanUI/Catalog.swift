import SwiftUI

/// Stable identifiers shared with catalog/components.json.
public enum SpanComponent: String, CaseIterable, Identifiable {
    case accordion, alert, avatar, bottomSheet = "bottom-sheet", button, card, checkbox, chip, closeButton = "close-button", controlField = "control-field", description, dialog, fieldError = "field-error", glassView = "glass-view", input, inputGroup = "input-group", inputOTP = "input-otp", label, linkButton = "link-button", listGroup = "list-group", menu, popover, portal, pressableFeedback = "pressable-feedback", radio, radioGroup = "radio-group", scrollShadow = "scroll-shadow", searchField = "search-field", select, separator, skeleton, skeletonGroup = "skeleton-group", slider, spinner, subMenu = "sub-menu", surface, `switch`, tabs, tagGroup = "tag-group", text, textArea = "text-area", textField = "text-field", themeBackground = "theme-background", toast
    public var id: String { rawValue }
}
public struct SpanCatalog: View {
    @Environment(\.colorScheme) var scheme
    @State private var query = ""
    @State private var path = NavigationPath()
    public init() {}
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        let baseResults = SpanComponent.allCases.filter { query.isEmpty || $0.rawValue.localizedCaseInsensitiveContains(query) }
        let motionResults = SpanMotionComponent.allCases.filter { query.isEmpty || $0.rawValue.localizedCaseInsensitiveContains(query) }
        let glassResults = SpanGlassComponent.allCases.filter { query.isEmpty || $0.rawValue.localizedCaseInsensitiveContains(query) }
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    if query.isEmpty { SpanText("Span",type:.h1); SpanDescription("118 native SwiftUI component families") }
                    SpanSearchField(text:$query)
                    if !baseResults.isEmpty { SpanListGroup {
                        ForEach(baseResults) { item in
                            Button { path.append(item) } label: { HStack { SpanText(item.rawValue); Spacer(); Image(systemName:"chevron.right").foregroundStyle(p.muted).font(.caption) }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical,12).contentShape(Rectangle()) }
                                .buttonStyle(.plain).accessibilityIdentifier("catalog-" + item.rawValue)
                            SpanSeparator()
                        }
                    } }
                    if !motionResults.isEmpty { if query.isEmpty { SpanText("Motion",type:.h2) }
                    SpanListGroup {
                        ForEach(motionResults) { item in
                            Button { path.append(item) } label: { HStack { SpanText(item.rawValue); Spacer(); Image(systemName:"chevron.right").foregroundStyle(p.muted).font(.caption) }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,12).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityIdentifier("catalog-" + item.rawValue)
                            SpanSeparator()
                        }
                    } }

                    if !glassResults.isEmpty {
                        if query.isEmpty { SpanText("Liquid Glass", type: .h2) }
                        SpanListGroup {
                            ForEach(glassResults) { item in
                                Button { path.append(item) } label: {
                                    HStack { SpanText(item.rawValue); Spacer(); Image(systemName: "chevron.right").foregroundStyle(p.muted).font(.caption) }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.vertical, 12).contentShape(Rectangle())
                                }.buttonStyle(.plain).accessibilityIdentifier("catalog-" + item.rawValue)
                                SpanSeparator()
                            }
                        }
                    }
                }.padding(20)
            }.scrollDismissesKeyboard(.interactively).background(p.background)
             .navigationTitle("Components").navigationDestination(for:SpanComponent.self) { component in SpanComponentExample(component) }
             .navigationDestination(for:SpanMotionComponent.self) { component in SpanMotionComponentExample(component) }
             .navigationDestination(for:SpanGlassComponent.self) { component in SpanGlassComponentExample(component) }
        }
    }
}
public struct SpanComponentExample: View {
    @Environment(\.colorScheme) var scheme
    let component:SpanComponent
    @State private var count=0
    @State private var checked=false
    @State private var expanded=false
    @State private var isPresented=false
    @State private var loading=true
    @State private var text=""
    @State private var code=""
    @State private var selected="News"
    @State private var options: Set<String> = ["news"]
    @State private var tags=[SpanTag("news",title:"News"),SpanTag("travel",title:"Travel"),SpanTag("gaming",title:"Gaming")]
    @State private var slider=40.0
    @State private var toast:String?
    public init(_ component:SpanComponent) { self.component = component }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        ScrollView {
            VStack(alignment:.leading,spacing:20) {
                SpanText(component.rawValue,type:.h2)
                SpanDescription("Native SwiftUI snippet")
                examples.accessibilityIdentifier("example-" + component.rawValue)
                SpanText("Interaction count: " + String(count),type:.bodySm,muted:true).accessibilityIdentifier("interaction-count")
            }.padding(20).frame(maxWidth:.infinity,alignment:.leading)
        }.background(p.background).navigationTitle(component.rawValue)
    }
    @ViewBuilder private var examples:some View {
        switch component {
        case .accordion:
            SpanAccordion("What is Span?",expanded:$expanded) { SpanDescription("A cross-platform component system with native implementations.") }
        case .alert:
            SpanAlert("Information",detail:"A message with context.")
            SpanAlert("Success",detail:"Your changes were saved.",color:.success)
            SpanAlert("Warning",detail:"Review before continuing.",color:.warning)
            SpanAlert("Error",detail:"Try again later.",color:.danger) { SpanButton("Retry",variant:.secondary) { count += 1 } }
        case .avatar:
            SpanFlowLayout { ForEach(SpanSize.allCases,id:\.self) { size in SpanAvatar(initials:"SP",size:size) }; ForEach(SpanColor.allCases,id:\.self) { color in SpanAvatar(initials:"SP",color:color,soft:true) } }
        case .bottomSheet:
            SpanBottomSheet(presented:$isPresented) { SpanButton("Open sheet") { isPresented = true } } content: { SpanText("Sheet content",type:.h3); SpanButton("Close") { isPresented = false; count += 1 } }
        case .button:
            SpanFlowLayout { ForEach(SpanSize.allCases,id:\.self) { size in SpanButton(size.rawValue,size:size) { count += 1 } } }
            SpanFlowLayout { ForEach(SpanButtonVariant.allCases,id:\.self) { variant in SpanButton(variant.rawValue,variant:variant) { count += 1 } } }
            SpanButton("Disabled") { count += 1 }.disabled(true)
            SpanButton("Full width",fullWidth:true) { count += 1 }
            SpanButton(iconOnly:true,action:{count += 1}) { Image(systemName:"plus") }.accessibilityLabel("Add")
        case .card:
            SpanCard(title:"Project",subtitle:"Manage your workspace") { SpanButton("Open project") { count += 1 } }
        case .checkbox:
            SpanCheckbox("Accept terms",checked:$checked)
            SpanCheckbox("Mixed",checked:$expanded,indeterminate:true)
            SpanCheckbox("Disabled",checked:$checked).disabled(true)
        case .chip:
            ForEach(SpanChipVariant.allCases,id:\.self) { variant in
                SpanText(variant.rawValue,type:.h6)
                SpanFlowLayout { ForEach(SpanColor.allCases,id:\.self) { color in SpanChip(color.rawValue,variant:variant,color:color) } }
            }
        case .closeButton:
            if !expanded { SpanControlField("Dismiss this message") { SpanCloseButton { expanded=true;count += 1 } } }
            SpanButton("Restore",variant:.secondary) { expanded=false }
        case .controlField:
            SpanControlField("Notifications",description:"Allow updates") { SpanSwitch(value:$checked) }
        case .description:
            SpanDescription("Optional description")
            SpanDescription("This value is invalid",invalid:true)
            SpanDescription("Disabled field",disabled:true)
        case .dialog:
            SpanDialog("Delete item?",presented:$isPresented) { SpanButton("Open dialog") { isPresented=true } } content: { SpanDescription("This action cannot be undone."); SpanButton("Delete",variant:.danger) { count += 1;isPresented=false } }
        case .fieldError:
            SpanFieldError("This field is required.")
            SpanFieldError("")
        case .glassView:
            ZStack { LinearGradient(colors:[.blue,.purple],startPoint:.topLeading,endPoint:.bottomTrailing); SpanGlassView { SpanText("Frosted glass",type:.h4) }.padding(28) }.frame(height:160).clipShape(RoundedRectangle(cornerRadius:20))
        case .input:
            SpanInput("Enter your name",text:$text)
            SpanInput("Password",text:$code,secure:true)
            SpanInput("Disabled",text:$text).disabled(true)
        case .inputGroup:
            SpanInputGroup("Email address",text:$text) { Image(systemName:"envelope") } suffix: { SpanCloseButton { text="" } }
        case .inputOTP:
            SpanInputOTP(code:$code)
            SpanDescription("Digits entered: " + String(code.count)).accessibilityIdentifier("otp-count")
        case .label:
            SpanLabel("Name")
            SpanLabel("Email",required:true)
        case .linkButton:
            SpanLinkButton("Terms",underline:true) { count += 1 }
            SpanLinkButton("Privacy policy") { count += 1 }
        case .listGroup:
            SpanListGroup { SpanListRow("Account",icon:"person") { count += 1 }; SpanSeparator(); SpanListRow("Settings",icon:"gearshape") { count += 1 } }
        case .menu:
            SpanMenu { Button("Edit") { count += 1 }; Button("Delete",role:.destructive) { count += 1 } } label: { SpanText("Show menu") }
        case .popover:
            SpanPopover(presented:$isPresented) { SpanButton("Show popover") { isPresented=true } } content: { SpanText("Popover content"); SpanButton("Dismiss") { isPresented=false;count += 1 } }
        case .portal:
            SpanPortal(shown:$isPresented) { SpanButton("Show overlay") { isPresented=true }.frame(height:160) } overlay: { SpanSurface { SpanText("Portal overlay"); SpanButton("Close") { isPresented=false;count += 1 } }.padding(12) }
        case .pressableFeedback:
            ForEach(SpanFeedback.allCases,id:\.self) { feedback in SpanPressableFeedback(feedback:feedback,action:{count += 1}) { SpanSurface { SpanText(feedback.rawValue) } } }
        case .radio:
            SpanRadio("Option A",selected:checked) { checked=true;count += 1 }
            SpanRadio("Option B",selected:!checked) { checked=false;count += 1 }
        case .radioGroup:
            SpanRadioGroup(options:["News","Travel","Gaming"],selection:$selected)
            SpanDescription("Selected: " + selected)
        case .scrollShadow:
            SpanScrollShadow { VStack(spacing:8) { ForEach(0..<16) { n in SpanSurface { SpanText("Item " + String(n+1)) } } } }.frame(height:240)
        case .searchField:
            SpanSearchField(text:$text)
            SpanDescription("Search: " + text)
        case .select:
            SpanSelect(options:["News","Travel","Gaming"],selection:$selected)
            SpanDescription("Selected: " + selected)
        case .separator:
            SpanText("Above"); SpanSeparator(); SpanText("Below")
            HStack { SpanText("Left"); SpanSeparator(vertical:true); SpanText("Right") }.frame(height:48)
        case .skeleton:
            SpanSkeleton(height:90,radius:20); SpanSkeleton(); SpanSkeleton(width:160)
        case .skeletonGroup:
            SpanSkeletonGroup(loading:loading) { SpanCard(title:"Loaded") { SpanDescription("Content is ready") } }
            SpanButton("Toggle loading") { loading.toggle() }
        case .slider:
            SpanSlider(value:$slider)
            SpanText(String(Int(slider)))
        case .spinner:
            HStack(spacing:20) { ForEach(SpanSize.allCases,id:\.self) { size in SpanSpinner(size:size) }; SpanSpinner(color:.success) }
        case .subMenu:
            SpanMenu { SpanSubMenu("Move to") { Button("Archive") { count += 1 }; Button("Inbox") { count += 1 } } } label: { SpanText("Options") }
        case .surface:
            ForEach(1...3,id:\.self) { level in SpanSurface(level:level) { SpanText("Surface " + String(level)) } }
        case .switch:
            SpanSwitch("Enabled",value:$checked); SpanDescription(checked ? "On" : "Off")
        case .tabs:
            SpanTabs(tabs:["News","Travel","Gaming"],selected:$selected); SpanCard(title:selected) { SpanDescription("Selected tab content") }
        case .tagGroup:
            SpanTagGroup(tags:tags,selected:$options,onRemove:{ id in tags.removeAll { $0.id == id };options.remove(id) })
            SpanButton("Reset tags",variant:.secondary) { tags=[SpanTag("news",title:"News"),SpanTag("travel",title:"Travel"),SpanTag("gaming",title:"Gaming")];options=["news"] }
        case .text:
            ForEach(SpanTextType.allCases,id:\.self) { type in SpanText(type.rawValue,type:type) }
        case .textArea:
            SpanTextArea("Enter a message",text:$text);SpanDescription(String(text.count) + " characters")
        case .textField:
            SpanTextField("Email",placeholder:"you@example.com",text:$text,description:"We'll never share your email",error:text.isEmpty || text.contains("@") ? nil : "Invalid email",required:true)
        case .themeBackground:
            SpanThemeBackground { SpanSurface { SpanText("Adaptive background"); SpanDescription("Follows system appearance") }.padding(20) }.frame(height:160)
        case .toast:
            SpanToast(message:$toast) { SpanButton("Show toast") { toast="Changes saved";count += 1 }.frame(height:160,alignment:.top) }
        }
    }
}
