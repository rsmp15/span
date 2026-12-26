"""Expose actual platform edit hint/focus/selection in the native SDK capture tree."""
import pathlib,sys
p=pathlib.Path(sys.argv[1]);s=p.read_text()
old='attribute(s,"text",node.getText());attribute(s,"content-desc",node.getContentDescription());'
assert s.count(old)==1,'Pinned helper serialization layout changed'
new=old+'\n    if (android.os.Build.VERSION.SDK_INT >= 26) attribute(s,"hint-text",node.getHintText());\n    attribute(s,"focused",Boolean.toString(node.isFocused()));\n    attribute(s,"selection-start",Integer.toString(node.getTextSelectionStart()));\n    attribute(s,"selection-end",Integer.toString(node.getTextSelectionEnd()));'
p.write_text(s.replace(old,new))
