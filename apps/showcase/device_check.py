"""Native runtime assertions. Screenshots/XML are captured after each assertion."""
import pathlib, subprocess, time, xml.etree.ElementTree as E, re, sys
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(["adb",*args])
def dump():
    adb("shell","uiautomator","dump","/sdcard/span-ui.xml")
    return E.fromstring(adb("shell","cat","/sdcard/span-ui.xml"))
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
def navigate_component(component):
    tap("Navigate up")
    tap_node(scroll_to(component))
    find("Flutter · Live native family example",60)
adb("shell","am","force-stop","dev.span.showcase")
adb("shell","monkey","-p","dev.span.showcase","-c","android.intent.category.LAUNCHER","1")
find("Components",80);shot("01-home")
tap("Components")
find("Button",45);shot("02-component-list")
tap("Button")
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
navigate_component("Checkbox")
toggle("Receive notifications","11-flutter-checkbox")
tap("language-kotlin");find("Kotlin · Live native family example",60)
toggle("Checkbox","12-kotlin-checkbox")
tap("variant-states");find("Kotlin · Live native focused example",60);toggle("Default","12a-kotlin-focused-checkbox")
tap("language-flutter");find("Flutter · Live native focused example",60);toggle("Default","12b-flutter-focused-checkbox")
navigate_component("Switch")
toggle("Push notifications","13-flutter-switch")
tap("language-kotlin");find("Kotlin · Live native family example",60)
toggle("Switch","14-kotlin-switch")
navigate_component("Motion Button")
find("Save changes",45);shot("15-flutter-motion-before");tap("Save changes");find("Saved",30);shot("16-flutter-motion-after")
tap("language-kotlin");find("Kotlin · Live native family example",60);tap("Primary");scroll_to("Clicks: 1");shot("17-kotlin-motion-after")
# Return to home and reopen, ensuring view lifecycle can re-create actual native engines.
tap("Navigate up");tap("Navigate up");tap("Components");swipe(False);tap("Button")
find("Small Button",60);scroll_to("Pressed: 0");shot("18-reopened-flutter")
print("Actual native state changes verified: Flutter + Kotlin button counters, checkbox and switch toggles, source links and copy.")
