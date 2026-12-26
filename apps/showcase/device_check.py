"""Actual emulator smoke/navigation checks and screenshots; fail on missing native UI."""
import pathlib, subprocess, time, xml.etree.ElementTree as E, re, os, sys
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(["adb",*args])
def dump():
    adb("shell","uiautomator","dump","/sdcard/span-ui.xml")
    b=adb("shell","cat","/sdcard/span-ui.xml")
    return E.fromstring(b)
def label(node):return " ".join([node.get("text",""),node.get("content-desc",""),node.get("resource-id","")]).strip()
def find(text,timeout=45):
    until=time.monotonic()+timeout
    while time.monotonic()<until:
        try:
            root=dump()
            for n in root.iter("node"):
                if text.lower() in label(n).lower():return n
        except Exception:pass
        time.sleep(1)
    (out/"last-ui.xml").write_bytes( adb("shell","cat","/sdcard/span-ui.xml"))
    raise AssertionError("Visible node not found: "+text)
def tap(text,timeout=45):
    n=find(text,timeout);s=[int(x) for x in re.findall(r"\d+",n.get("bounds",""))]
    assert len(s)==4,s
    adb("shell","input","tap",str((s[0]+s[2])//2),str((s[1]+s[3])//2));time.sleep(1)
def shot(name):
    (out/(name+".png")).write_bytes(adb("exec-out","screencap","-p"))
    (out/(name+".xml")).write_bytes(adb("shell","cat","/sdcard/span-ui.xml"))
adb("shell","am","force-stop","dev.span.showcase")
adb("shell","monkey","-p","dev.span.showcase","-c","android.intent.category.LAUNCHER","1")
find("Components",80);shot("01-home")
tap("Components")
find("Button",45);shot("02-component-list")
tap("Button")
find("Live native family example",60)
# Actual Flutter engine's rendered button label (not a React Native approximation).
find("Small Button",60);shot("03-flutter-live")
tap("Small Button")
shot("04-flutter-pressed")
tap("language-kotlin")
find("Live native family example",60)
find("Primary",60);shot("05-kotlin-live")
tap("Primary");shot("06-kotlin-pressed")
tap("source-mode");find("Kotlin · Family usage source",30);shot("07-kotlin-source")
tap("language-swift");find("Swift preview unavailable",30);tap("source-mode");find("Swift · Family usage source",30);shot("08-swift-source")
tap("language-flutter");tap("source-mode");find("Flutter · Family usage source",30);shot("09-flutter-source")
tap("reference-mode");shot("10-original-rn-reference")
print("Actual Android UI visited: original home/list, live Flutter and Compose native views with tap, all 3 source tabs, RN reference.")
