"""Expose actual Android edit-field hint metadata in the SDK capture helper.

Flutter 3.47 Android BaseRoleConfigurator maps a semantics text field's
label/hint to AccessibilityNodeInfo.setHintText, not contentDescription.
The base helper serializes text/description/bounds; add the actual runtime
hint value without modifying the application or synthesizing a label.
"""
import pathlib,sys
p=pathlib.Path(sys.argv[1])
s=p.read_text()
old='attribute(s,"text",node.getText());attribute(s,"content-desc",node.getContentDescription());'
assert s.count(old)==1,'Pinned helper serialization layout changed'
new=old+'\n    if (android.os.Build.VERSION.SDK_INT >= 26) attribute(s,"hint-text",node.getHintText());'
p.write_text(s.replace(old,new))
