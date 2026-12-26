"""Install the focused native preview router atop the pinned Flutter embed."""
import pathlib,sys,shutil
module=pathlib.Path(sys.argv[1]);overlay=pathlib.Path(__file__).parent
shutil.copy2(overlay/"focused_span_example.dart",module/"lib/focused_span_example.dart")
file=module/"lib/main.dart";s=file.read_text()
def replace(before,after):
    global s
    if s.count(before)!=1:raise RuntimeError("Flutter embed anchor changed: "+before[:70])
    s=s.replace(before,after,1)
replace("import 'package:span/span.dart';","import 'package:span/span.dart';\nimport 'focused_span_example.dart';")
replace("'variantMode': 'all',","'variantMode': hasFocusedVariant(componentId,variant) ? 'focused' : 'all',")
replace("key: ValueKey(selection.componentId),","key: ValueKey('${selection.componentId}/${selection.variant}'),")
replace("body: builder == null","body: hasFocusedVariant(selection.componentId,selection.variant)\n          ? Center(child:SingleChildScrollView(padding: const EdgeInsets.all(20),\n              child: FocusedSpanExample(id:selection.componentId,variant:selection.variant!)))\n          : builder == null")
file.write_text(s)
