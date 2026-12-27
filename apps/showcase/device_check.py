"""Native runtime assertions. Screenshots/XML are captured after each assertion."""
import pathlib, subprocess, time, xml.etree.ElementTree as E, re, sys, json
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(["adb",*args])
def dump():
    adb("shell","uiautomator","dump","/sdcard/span-ui.xml")
    return E.fromstring(adb("shell","cat","/sdcard/span-ui.xml"))
def capture_failure(kind,value,traceback):
    # Diagnostic only; a failed native assertion still fails the workflow.
    try:
        (out/"failure-screenshot.png").write_bytes(adb("exec-out","screencap","-p"))
        dump()
        (out/"failure-ui.xml").write_bytes(adb("shell","cat","/sdcard/span-ui.xml"))
        (out/"failure-logcat.txt").write_bytes(adb("logcat","-d","-s","SpanHost:I","AndroidRuntime:E","flutter:E","ActivityTaskManager:I","*:S"))
    except Exception as error:print("Failure diagnostics unavailable:",error)
    sys.__excepthook__(kind,value,traceback)
sys.excepthook=capture_failure
def label(n):return " ".join([n.get("text",""),n.get("content-desc",""),n.get("resource-id","")]).strip()
def matches(n,text):return text.lower() in label(n).lower()
def find(text,timeout=45,condition=lambda n:True):
    until=time.monotonic()+timeout
    while time.monotonic()<until:
        try:
            root=dump()
            for n in root.iter("node"):
                if matches(n,text) and condition(n):return n
        except Exception:pass
        time.sleep(.6)
    (out/"last-ui.xml").write_bytes(adb("shell","cat","/sdcard/span-ui.xml"))
    raise AssertionError("Visible node not found: "+text)
def tap_node(n):
    s=[int(x) for x in re.findall(r"\d+",n.get("bounds",""))]
    assert len(s)==4,s
    adb("shell","input","tap",str((s[0]+s[2])//2),str((s[1]+s[3])//2));time.sleep(.8)
def tap(text,timeout=45):tap_node(find(text,timeout))
def screen():
    size=adb("shell","wm","size").decode()
    w,h=map(int,re.findall(r"(\d+)x(\d+)",size)[-1]);return w,h
def swipe(up=True):
    w,h=screen();start,end=(int(h*.82),int(h*.30)) if up else (int(h*.30),int(h*.82))
    adb("shell","input","swipe",str(w//2),str(start),str(w//2),str(end),"420");time.sleep(.65)
def scroll_to(text,n=14):
    for _ in range(n+1):
        root=dump()
        for node in root.iter("node"):
            if matches(node,text):return node
        swipe()
    raise AssertionError("Scrolled but could not find "+text)
def shot(name):
    dump()
    (out/(name+".png")).write_bytes(adb("exec-out","screencap","-p"))
    (out/(name+".xml")).write_bytes(adb("shell","cat","/sdcard/span-ui.xml"))
def control_bounds(n):
    return tuple(int(x) for x in re.findall(r"\d+",n.get("bounds","")))
def checkable(n):
    return n.get("checkable")=="true" and n.get("enabled")=="true" and n.get("clickable")=="true"
def labelled_control(root,label_name):
    # Compose may expose the accessible label on the checkable parent OR a
    # child after the checkmark is added. Resolve that same control in both states.
    return next((n for n in root.iter("node") if checkable(n) and
         any(matches(child,label_name) for child in n.iter("node"))),None)
def await_control(predicate,description,timeout=30):
    until=time.monotonic()+timeout
    while time.monotonic()<until:
        try:
            result=predicate(dump())
            if result is not None:return result
        except Exception:pass
        time.sleep(.6)
    (out/"last-ui.xml").write_bytes(adb("shell","cat","/sdcard/span-ui.xml"))
    raise AssertionError("Expected control state not found: "+description)
def toggle(label_name,name):
    n=await_control(lambda root:labelled_control(root,label_name),label_name)
    state=n.get("checked");bounds=control_bounds(n)
    assert len(bounds)==4 and state in ("true","false"),(bounds,state)
    shot(name+"-before");tap_node(n)
    def same_control(root):
        return next((x for x in root.iter("node") if checkable(x)
            and control_bounds(x)==bounds
            and any(matches(child,label_name) for child in x.iter("node"))
            and x.get("checked")!=state),None)
    n=await_control(same_control,label_name+" at "+str(bounds)+" to change from "+state)
    shot(name+"-after");print(name, bounds, state,"=>",n.get("checked"))
def navigate_component(component,focused=False):
    tap("Navigate up")
    tap_node(scroll_to(component))
    find("Flutter · Live native "+("focused" if focused else "family")+" example",60)
def tap_variant(variant):
    wanted="variant-"+variant
    # Use the existing actual horizontal strip's current bounds. Reset to its start
    # before scanning left-to-right, so different viewport widths remain testable.
    for direction in ("right","left"):
        for _ in range(10):
            root=dump()
            for node in root.iter("node"):
                if node.get("resource-id","")==wanted:
                    bounds=control_bounds(node)
                    if len(bounds)==4 and bounds[2]-bounds[0]>24 and bounds[3]>bounds[1]:
                        tap_node(node);return
            strip=next((n for n in root.iter("node") if n.get("resource-id","")=="reference-variant-strip"),None)
            if strip is None:
                # Native scroll views without exposed RN testID: locate the strip by
                # its visible variant controls and swipe at their actual centre.
                nodes=[n for n in root.iter("node") if n.get("resource-id","").startswith("variant-")]
                assert nodes,"Variant strip is absent"
                w,_=screen();a,y,b,z=control_bounds(nodes[0]);left,right=int(.10*w),int(.90*w)
            else:
                left,y,right,z=control_bounds(strip)
            x1,x2=(left+(right-left)//8,right-(right-left)//8)
            if direction=="left":x1,x2=x2,x1
            adb("shell","input","swipe",str(x1),str((y+z)//2),str(x2),str((y+z)//2),"400")
            time.sleep(.5)
    raise AssertionError("Could not reach usage "+variant)
def unavailable_toggle(label_name,name):
    def lookup(root):
        return next((n for n in root.iter("node") if n.get("checkable")=="true" and n.get("enabled")=="false"
            and any(matches(child,label_name) for child in n.iter("node"))),None)
    n=await_control(lookup,label_name+" disabled");state=n.get("checked");bounds=control_bounds(n)
    assert state in ("true","false") and len(bounds)==4,(state,bounds)
    shot(name+"-before");tap_node(n)
    n=await_control(lookup,label_name+" stays disabled")
    assert control_bounds(n)==bounds and n.get("checked")==state,(state,n.attrib)
    shot(name+"-after");print(name,bounds,"disabled and unchanged",state)
def assert_centered_kotlin_label(label_text,tolerance_fraction):
    # The Compose accessibility tree exposes both the clickable button bounds
    # and its separate text child, so reject left aligned full-width content.
    def lookup(root):
        for parent in root.iter("node"):
            if parent.get("clickable")!="true" or parent.get("enabled")!="true":continue
            for child in parent.iter("node"):
                if child is not parent and child.get("text")==label_text:
                    return parent,child
        return None
    parent,child=await_control(lookup,"clickable Compose button with label "+label_text)
    button=control_bounds(parent);title=control_bounds(child)
    assert len(button)==4 and len(title)==4
    width=button[2]-button[0]
    delta=abs((title[0]+title[2])/2-(button[0]+button[2])/2)
    assert width>0 and delta<=width*tolerance_fraction,(label_text,button,title,delta)
    print("Centered Kotlin label", label_text, "anchor drift",round(delta,1),"px of",width)
def assert_hidden(text,timeout=12):
    until=time.monotonic()+timeout
    while time.monotonic()<until:
        if not any(matches(n,text) for n in dump().iter("node")):return
        time.sleep(.5)
    raise AssertionError("Accordion answer unexpectedly remains visible: "+text)
def kotlin_faq_target(title):
    # Resolve the actual enabled clickable Compose ancestor, not a nested
    # accessibility label. Match this exact reference question only.
    def lookup(root):
        return next((n for n in root.iter("node") if n.get("clickable")=="true" and n.get("enabled")=="true"
            and any(title in (child.get("text"),child.get("content-desc")) for child in n.iter("node"))),None)
    return await_control(lookup,"clickable Kotlin FAQ "+title)
def tap_faq(language,title):
    if language!="kotlin":tap(title);return
    node=kotlin_faq_target(title)
    print("Actual Kotlin FAQ target",title,control_bounds(node))
    tap_node(node)

def open_faq(language,title,answer,name):
    tap_faq(language,title)
    try:
        find(answer,12 if language=="kotlin" else 30)
        return
    except AssertionError:
        if language!="kotlin":raise
        # A moving centered accordion can place the real expanded answer just
        # below the preview viewport. Check the actual scroll surface before
        # any retry; never toggle a genuinely expanded row closed.
        shot(name+"-initial-attempt")
        for _ in range(2):
            root=dump()
            if any(matches(n,answer) for n in root.iter("node")):return
            swipe(True)
        root=dump()
        if any(matches(n,answer) for n in root.iter("node")):return
        # One bounded physical retry only after the answer remains absent in
        # the viewport and its scroll range. This must still produce the
        # actual same question's answer, or CI fails.
        swipe(False)
        print("Kotlin FAQ initial tap did not reveal answer; retry exact clickable row",title)
        tap_faq(language,title)
        find(answer,30)
def faq_examples(language):
    name=language.capitalize()
    q1="How do I place an order?"
    q2="Can I modify or cancel my order?"
    q3="How much does shipping cost?"
    q4="Do you ship internationally?"
    a1="Add items to your cart"
    a2="You can change or cancel an order"
    a3="Standard delivery is free"
    a4="We deliver to more than 60 countries"
    tap("language-"+language)
    for variant in ("default-variant","surface-variant","multiple-selection","without-separators"):
        tap_variant(variant)
        find(name+" · Live native focused example",60)
        find("Reference: "+variant.replace("-"," "),30)
        for title in (q1,q2,q3):find(title,30)
        if variant in ("default-variant","surface-variant"):find(q4,30)
        else:assert_hidden(q4)
        if variant=="default-variant":
            find(a2,30);assert_hidden(a1);shot("faq-"+language+"-"+variant+"-before")
            open_faq(language,q1,a1,"faq-"+language+"-"+variant);find(q2,30);assert_hidden(a2)
        elif variant=="multiple-selection":
            find(a1,30);find(a3,30);assert_hidden(a2);shot("faq-"+language+"-"+variant+"-before")
            open_faq(language,q2,a2,"faq-"+language+"-"+variant);find(a1,30);find(a3,30)
            tap_faq(language,q1);find(q1,30);assert_hidden(a1);find(a2,30);find(a3,30)
        elif variant=="surface-variant":
            assert_hidden(a1);assert_hidden(a2);assert_hidden(a3);assert_hidden(a4)
            shot("faq-"+language+"-"+variant+"-before")
            open_faq(language,q4,a4,"faq-"+language+"-"+variant)
        else:
            assert_hidden(a1);assert_hidden(a2);assert_hidden(a3)
            shot("faq-"+language+"-"+variant+"-before")
            open_faq(language,q3,a3,"faq-"+language+"-"+variant)
        shot("faq-"+language+"-"+variant+"-after")
        print(language,variant,"actual FAQ default/selection state verified")
def focused_button_examples(language):
    counter="Pressed" if language=="flutter" else "Clicks"
    name=language.capitalize()
    tap("language-"+language)
    for variant,controls,action in [
        ("width-alignment",["Full Width Button","Start","Center","End"],"Full Width Button"),
        ("with-icons",["Add Member","Download","Delete"],"Add Member"),
        ("icon-only",["Attach file","Favorite","Delete"],"Favorite"),
    ]:
        tap_variant(variant);find(name+" · Live native focused example",60)
        find("Reference: "+variant.replace("-"," "),30)
        for control in controls:find(control,30)
        if language=="kotlin" and variant=="width-alignment":assert_centered_kotlin_label("Full Width Button",.05)
        if language=="kotlin" and variant=="with-icons":
            for label_text in controls:assert_centered_kotlin_label(label_text,.10)
        find(counter+": 0",30);shot("button-"+language+"-"+variant+"-before")
        tap(action);find(counter+": 1",30);shot("button-"+language+"-"+variant+"-after")
        print(language,variant,"counter 0->1")

def open_catalog_component(title):
    # A real autocomplete selection may leave the IME open or auto-dismiss it.
    # Never send an unconditional Android BACK here. Inspect whether the host is
    # currently at a preview, the actual Components list, or the Home tile.
    list_ready=False
    for _ in range(6):
        root=dump()
        nodes=list(root.iter("node"))
        preview=any(n.get("resource-id")=="language-flutter" for n in nodes)
        up=next((n for n in nodes if n.get("content-desc")=="Navigate up" and n.get("clickable")=="true"),None)
        components=any(n.get("text")=="Components" and n.get("class")=="android.view.View" for n in nodes)
        if components and up is not None and not preview:
            list_ready=True;break
        if preview and up is not None:
            tap_node(up);continue
        home=next((n for n in nodes if n.get("clickable")=="true" and
            (n.get("content-desc") or "").startswith("Components, Explore all components")),None)
        if home is not None:
            tap_node(home);continue
        time.sleep(.8)
    assert list_ready,"Could not reach actual Components list"
    for direction in (False,True):
        previous=None;unchanged=0
        for _ in range(26):
            root=dump()
            signature=tuple((n.get("text"),n.get("content-desc"),n.get("bounds")) for n in root.iter("node"))
            target=next((n for n in root.iter("node") if n.get("clickable")=="true" and n.get("enabled")=="true"
                and any(any((child.get(key) or "").strip().lower()==title.lower() for key in ("text","content-desc")) for child in n.iter("node"))),None)
            if target is not None:
                tap_node(target);find("language-flutter",60);return
            unchanged=unchanged+1 if signature==previous else 0
            if unchanged>=2:break
            previous=signature;swipe(direction)
    raise AssertionError("Unable to reach documented component "+title)

def picker_candidate(root,words,include_id=False,exact=False):
    # Use the actual enabled clickable OS row/control, never a nonclickable
    # generic Downloads toolbar heading. A visible label may be its child.
    for node in root.iter("node"):
        if node.get("clickable")!="true" or node.get("enabled")!="true":continue
        if "documentsui" not in (node.get("package") or "").lower():continue
        if "Preview the file" in (node.get("content-desc") or ""):continue
        bounds=control_bounds(node)
        if len(bounds)!=4 or bounds[2]<=bounds[0] or bounds[3]<=bounds[1]:continue
        for label in node.iter("node"):
            fields=[label.get("text") or "",label.get("content-desc") or ""]
            if include_id:fields.append(label.get("resource-id") or "")
            if any((word.lower()==field.strip().lower()) if exact else (word.lower() in field.lower()) for word in words for field in fields):
                return node
    return None

def seeded_attachment():
    # Seed one harmless local fixture on the ephemeral emulator. Select it by
    # exact visible filename, never the DocumentsUI external-preview icon.
    filename="Span-host-demo.txt"
    fixture=out/filename;fixture.write_text("Span embedded host document callback validation\n")
    adb("shell","mkdir","-p","/sdcard/Download")
    adb("push",str(fixture),"/sdcard/Download/"+filename)
    adb("shell","am","broadcast","-a","android.intent.action.MEDIA_SCANNER_SCAN_FILE","-d","file:///sdcard/Download/"+filename)
    return filename

def require_documentsui():
    root=dump()
    assert not any(matches(node,"Could not open file picker") for node in root.iter("node")),"Actual Flutter picker launch failed"
    active=adb("shell","dumpsys","activity","activities").decode(errors="replace")
    resumed=[line for line in active.splitlines() if "mResumedActivity" in line or "topResumedActivity" in line]
    assert any("documentsui" in line.lower() for line in resumed),"No actual DocumentsUI activity on picker launch"
    assert any("documentsui" in (node.get("package") or "").lower() for node in root.iter("node")),"No actual DocumentsUI accessibility package"
    return root

def cancel_flutter_attachment():
    tap("Add attachment");time.sleep(2);require_documentsui();shot("expanded-flutter-picker-cancel-open")
    adb("shell","input","keyevent","KEYCODE_BACK")
    find("Selection cancelled",30)
    find("Add attachment",30,lambda n:n.get("enabled")=="true" and n.get("clickable")=="true")
    focus=adb("shell","dumpsys","activity","activities").decode(errors="replace")
    assert any("dev.span.showcase" in line for line in focus.splitlines() if "mResumedActivity" in line or "topResumedActivity" in line),"Cancelled DocumentsUI did not return to host"
    shot("expanded-flutter-picker-cancelled")
    log=adb("logcat","-d","-s","SpanHost:I","*:S").decode(errors="replace")
    assert log.count("MainActivity picker callback request=222 result=0 handled=true")==1,"Actual cancellation did not reach native engine exactly once"
    assert log.count("Flutter activity result request=222 result=0 handled=true")==1,"Actual Flutter cancellation callback not handled exactly once"

def select_embedded_attachment(language,trigger,status):
    filename=seeded_attachment()
    tap(trigger);time.sleep(2);shot("expanded-"+language+"-picker-open")
    root=require_documentsui()
    selected=False
    for _ in range(10):
        root=dump()
        item=picker_candidate(root,[filename],exact=True)
        if item is not None:
            # Confirm visible exact text separately and tap its physical center.
            label=next((n for n in item.iter("node") if n.get("text")==filename and
                "documentsui" in (n.get("package") or "").lower() and
                "Preview the file" not in (n.get("content-desc") or "")),None)
            if label is not None:
                bounds=control_bounds(label)
                if len(bounds)==4 and bounds[2]>bounds[0] and bounds[3]>bounds[1]:
                    tap_node(label);selected=True;break
        folder=picker_candidate(root,["Downloads"],exact=True)
        if folder is not None:tap_node(folder);continue
        nav=picker_candidate(root,["show roots","open navigation drawer","show navigation drawer","toolbar_navigation","navigation_button"],include_id=True)
        if nav is not None:tap_node(nav);continue
        internal=picker_candidate(root,["internal storage","pixel","emulated"])
        if internal is not None:tap_node(internal);continue
        download=picker_candidate(root,["Download"],exact=True)
        if download is not None:tap_node(download);continue
        time.sleep(.8)
    assert selected,"Native embedded "+language+" document picker did not expose seeded file"
    for _ in range(6):
        root=dump()
        if any(matches(node,status) for node in root.iter("node")):break
        active=adb("shell","dumpsys","activity","activities").decode(errors="replace")
        if "documentsui" in active.lower():
            action=next((node for node in root.iter("node") if (node.get("text") or "").strip().lower() in ("open","select","done")),None)
            if action is not None:tap_node(action)
        time.sleep(.8)
    find(status,30);find(filename,30)
    focus=adb("shell","dumpsys","activity","activities").decode(errors="replace")
    (out/("expanded-"+language+"-picker-return-focus.txt")).write_text(focus)
    assert any("dev.span.showcase" in line for line in focus.splitlines() if "mResumedActivity" in line or "topResumedActivity" in line),"Actual file picker did not return to embedded host"
    shot("expanded-"+language+"-attachment-picked")
    if language=="flutter":
        native_log=adb("logcat","-d","-s","SpanHost:I","*:S").decode(errors="replace")
        assert "Flutter file selector registered: true" in native_log
        assert "Flutter ActivityControlSurface attached" in native_log
        assert native_log.count("Flutter activity result request=222 result=-1 handled=true")==1,"Actual Flutter file_selector OS callback not forwarded/handled exactly once"
        assert native_log.count("MainActivity picker callback request=222 result=-1 handled=true")==1,"Actual MainActivity picker result not handled exactly once"
        (out/"expanded-flutter-picker-bridge.txt").write_text("\n".join(line for line in native_log.splitlines() if "Flutter file selector registered" in line or "Flutter ActivityControlSurface attached" in line or "Flutter activity result request=" in line or "MainActivity picker callback" in line))
    print(language,"native document picker returned seeded local filename to embedded host")

def tap_native_editable(hint):
    # Actual Flutter Android baseline evidence exposes a single clickable
    # android.widget.EditText with the hint omitted from text/content-desc.
    # Resolve that native field, never tap guessed coordinates or a label only.
    def lookup(root):
        fields=[n for n in root.iter("node") if n.get("class")=="android.widget.EditText"
            and n.get("enabled")=="true" and n.get("clickable")=="true"]
        named=[n for n in fields if matches(n,hint)]
        if len(named)==1:return named[0]
        return fields[0] if len(fields)==1 else None
    n=await_control(lookup,"unique actual Android editable field for "+hint,45)
    print("Native editable target",hint,control_bounds(n));tap_node(n)

def unavailable_source(language):
    tap("language-"+language);tap("source-mode")
    title={"flutter":"Flutter","kotlin":"Kotlin","swift":"Swift"}[language]
    find(title+" · Source unavailable",30);find("No verified source snippet",30)
    assert_hidden("copy-code")
    shot("expanded-"+language+"-source-unavailable")

def expanded_examples(documentation,flutter_registered,kotlin_registered):
    # Test actual compiled runtime availability and documentation independently.
    # A native package with no verified published snippet still runs its real,
    # registered preview, but the source tab must honestly show unavailable.
    def supported(id,language):
        return bool(documentation[id].get("swiftui" if language=="swift" else language))
    def actual(id,language):
        registered=flutter_registered if language=="flutter" else kotlin_registered
        present=id in registered
        assert present or not supported(id,language),(id,language,"documented but absent from native registry")
        return present
    if "glass-button" in documentation:
        open_catalog_component("Glass Button")
        if actual("glass-button","flutter"):
            find("Flutter · Live native family example",60)
            find("Glass status: Ready",60);tier_root=dump()
            tiers=[name for name in ("Optical glass","Translucent fallback") if any(matches(node,name) for node in tier_root.iter("node"))]
            assert len(tiers)==1,tiers
            print("Embedded Flutter actual glass tier:",tiers[0]);shot("expanded-flutter-glass-before")
            tap_node(find("Continue",30,lambda n:n.get("clickable")=="true" and n.get("enabled")=="true"));find("Glass status: Pressed",30);shot("expanded-flutter-glass-after")
        if not supported("glass-button","flutter"):unavailable_source("flutter")
        if actual("glass-button","kotlin"):
            tap("language-kotlin");find("Kotlin · Live native family example",60);find("Ready",30)
            tap("Continue");find("Pressed 1",30);shot("expanded-kotlin-glass-after")
        if not supported("glass-button","kotlin"):unavailable_source("kotlin")
        if not supported("glass-button","swift"):unavailable_source("swift")
        else:
            tap("language-swift");tap("source-mode");find("Swift · Family usage source",30)
            find("packages/swift/",30);tap("copy-code");find("Copied",30);shot("expanded-swift-glass-source")
    if "autocomplete" in documentation:
        open_catalog_component("Autocomplete")
        if actual("autocomplete","flutter"):
            find("Flutter · Live native family example",60)
            tap_native_editable("Search city");adb("shell","input","text","Bo")
            find("Boston",30);tap("Boston");find("Selected Boston",30);shot("expanded-flutter-autocomplete-after")
        if not supported("autocomplete","flutter"):unavailable_source("flutter")
        if actual("autocomplete","kotlin"):
            tap("language-kotlin");find("Kotlin · Live native family example",60)
            tap_native_editable("Find a place");adb("shell","input","text","Te")
            find("Texas",30);tap("Texas");find("Selected: Texas",30);shot("expanded-kotlin-autocomplete-after")
        if not supported("autocomplete","kotlin"):unavailable_source("kotlin")
    if "motion-parallax-carousel" in documentation:
        open_catalog_component("Motion Parallax Carousel")
        if actual("motion-parallax-carousel","flutter"):
            find("Flutter · Live native family example",60)
            find("Highland",60);find("1 / 3",30);tap("Next card");find("Card 2",40);find("2 / 3",30);find("Coastline",30);shot("expanded-flutter-parallax-after")
        if not supported("motion-parallax-carousel","flutter"):unavailable_source("flutter")
        if actual("motion-parallax-carousel","kotlin"):
            tap("language-kotlin");find("Kotlin · Live native family example",60)
            find("Page: coast",30);tap("Next ›");find("Page: summit",40);shot("expanded-kotlin-parallax-after")
        if not supported("motion-parallax-carousel","kotlin"):unavailable_source("kotlin")

adb("shell","am","force-stop","dev.span.showcase")
adb("logcat","-c")
adb("shell","monkey","-p","dev.span.showcase","-c","android.intent.category.LAUNCHER","1")
find("Components",80);shot("01-home")
tap("Components")
find("Button",45);shot("02-component-list")
# Highest-risk native product gate first; all previous physical checks follow.
open_catalog_component("Chat Attachment")
find("Flutter · Live native family example",60)
find("Add attachment",60);shot("expanded-flutter-attachment-before")
cancel_flutter_attachment()
select_embedded_attachment("flutter","Add attachment","1 attached")
tap("language-kotlin");find("Kotlin · Live native family example",60)
find("Span-sample-note.txt",30);find("1 attachment(s)",30);shot("expanded-kotlin-attachment-before")
tap("Remove");find("0 attachment(s)",30);shot("expanded-kotlin-attachment-after")
select_embedded_attachment("kotlin","+ Attach files","1 attachment(s)")
tap("Remove");find("0 attachment(s)",30)
# Return to the exact prior original Button flow and preserve every gate.
open_catalog_component("Button")
find("Flutter · Live native focused example",60)
find("Small Button",60);shot("03-flutter-live")
tap("Small Button")
scroll_to("Pressed: 1");shot("04-flutter-pressed")
tap("language-kotlin");tap("variant-variants")
find("Kotlin · Live native focused example",60)
find("Primary",60);shot("05-kotlin-live")
tap("Primary");scroll_to("Clicks: 1");shot("06-kotlin-pressed")
tap("source-mode");find("Kotlin · Focused usage source",30);find("apps/showcase/FocusedSpanExample.kt",30);shot("07-kotlin-source")
tap("copy-code");find("Copied",30)
tap("language-swift");find("Swift",30);tap("source-mode");find("Swift · Family usage source",30);find("packages/swift/",30);shot("08-swift-source")
tap("language-flutter");tap("source-mode");find("Flutter · Focused usage source",30);find("apps/showcase/focused_span_example.dart",30);shot("09-flutter-source")
tap("native-mode");tap("variant-variants");find("Reference: variants",30)
tap("reference-mode");find("Danger Soft",30);shot("10-original-rn-reference-variants")
# Original RN variant selector remains available; switching reference does not claim native parity.
tap("native-mode")
focused_button_examples("flutter");focused_button_examples("kotlin")
tap("Navigate up");swipe(False);tap_node(scroll_to("Accordion"));find("Flutter · Live native focused example",60)
faq_examples("flutter");faq_examples("kotlin")
navigate_component("Checkbox",focused=True)
toggle("Subscribe to newsletter","11-flutter-checkbox")
tap("language-kotlin");find("Kotlin · Live native focused example",60)
toggle("Subscribe to newsletter","12-kotlin-checkbox")
tap("variant-states");find("Kotlin · Live native focused example",60);toggle("Default","12a-kotlin-focused-checkbox")
tap("language-flutter");find("Flutter · Live native focused example",60);toggle("Default","12b-flutter-focused-checkbox")
navigate_component("Switch",focused=True)
toggle("Enable notifications","13-flutter-switch")
tap_variant("states");find("Flutter · Live native focused example",60)
toggle("Email notifications","13a-flutter-focused-switch");unavailable_toggle("Push notifications","13b-flutter-disabled-switch")
tap("language-kotlin");find("Kotlin · Live native focused example",60)
toggle("Email notifications","14a-kotlin-focused-switch");unavailable_toggle("Push notifications","14b-kotlin-disabled-switch")
tap_variant("default");find("Kotlin · Live native focused example",60)
toggle("Enable notifications","14-kotlin-switch")
navigate_component("Motion Button")
find("Save changes",45);shot("15-flutter-motion-before");tap("Save changes");find("Saved",30);shot("16-flutter-motion-after")
tap("language-kotlin");find("Kotlin · Live native family example",60);tap("Primary");scroll_to("Clicks: 1");shot("17-kotlin-motion-after")
# Return to home and reopen, ensuring view lifecycle can re-create actual native engines.
tap("Navigate up");tap("Navigate up");tap("Components");swipe(False);tap("Button")
find("Small Button",60);scroll_to("Pressed: 0");shot("18-reopened-flutter")
documentation={row["id"]:row for row in json.loads(pathlib.Path("catalog/components.json").read_text())["components"]}
documented=set(documentation)
assert len(documented)==133 and all(row.get("flutter") and row.get("kotlin") and row.get("swiftui") for row in documentation.values()),"Exact complete 399 source availability map required"
registry_log=adb("logcat","-d","-s","SpanHost:I","*:S").decode(errors="replace")
registries=re.findall(r"Kotlin native registry: ([a-z0-9,-]+)",registry_log)
assert registries,"Native Kotlin registry bridge did not report actual registry"
actual=set(registries[-1].split(","))
flutter_actual=set(json.loads((out.parent/"provenance/flutter-native-registry.json").read_text()))
assert flutter_actual==documented,("Flutter actual native registry mismatch",sorted(documented-flutter_actual),sorted(flutter_actual-documented))
assert actual==documented,("Kotlin actual native registry mismatch",sorted(documented-actual),sorted(actual-documented))
expanded_examples(documentation,flutter_actual,actual)
print(f"Flutter embedded registry: {len(flutter_actual&documented)} of {len(documented)} documented families; missing {sorted(documented-flutter_actual)}")
assert {"button","checkbox","switch","motion-button"}<=actual
(out/"kotlin-runtime-registry.json").write_text(json.dumps({"registered":sorted(actual),"documented":sorted(documented),"registeredAndDocumented":sorted(actual&documented),"missingFromRuntime":sorted(documented-actual)},indent=2)+"\n")
print(f"Kotlin runtime registry: {len(actual&documented)} of {len(documented)} documented families; missing {sorted(documented-actual)}")
print("Actual native state changes verified: Flutter + Kotlin button counters, focused width/icon controls, checkbox + switch toggles and disabled states, source links and copy.")
