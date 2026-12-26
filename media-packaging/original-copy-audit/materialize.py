"""Materialize original copied text in independent per-component units.
No runtime stubs or source modifications: Kotlin gets a unique package and Swift
only its colliding ExampleView symbol renamed for batch compilation.
"""
import json,pathlib,sys,subprocess
lang=sys.argv[1]
base=pathlib.Path.cwd()
data=json.loads((pathlib.Path(__file__).parent/'copyable-examples.json').read_text())
expected={"flutter":[44,62],"kotlin":[37,47],"swift":[44,62]}
for index,(pin,snippets) in enumerate(data[lang].items()):
    group=["core","motion"][index]; checkout=base/f"native-{group}"
    assert subprocess.check_output(['git','-C',str(checkout),'rev-parse','HEAD'],text=True).strip()==pin
    assert len(snippets)==expected[lang][index]
    print(lang,group,pin,len(snippets),flush=True)
    native=checkout/'packages'/lang
    if lang=="flutter":
        root=pathlib.Path('/tmp')/f'span-copy-flutter-{group}'
        (root/'lib').mkdir(parents=True,exist_ok=True)
        for cid,code in snippets.items():
            (root/'lib'/(cid.replace('-','_')+'.dart')).write_text(code)
        (root/'pubspec.yaml').write_text("name: span_original_copy_examples\nenvironment:\n  sdk: ^3.13.0\ndependencies:\n  flutter:\n    sdk: flutter\n  span:\n    path: '"+str(native)+"'\n")
    elif lang=="kotlin":
        root=native/'catalog/src/main/kotlin/dev/span/docs_samples'
        root.mkdir(parents=True,exist_ok=True)
        for cid,code in snippets.items():
            name=cid.replace('-','_')
            assert not code.startswith('package ')
            (root/(name+'.kt')).write_text('package dev.span.docs_samples.'+name+'\n\n'+code+'\n')
    elif lang=="swift":
        root=native/'DocsCopyExamples'; target=root/'Sources/SpanDocsExamples'
        target.mkdir(parents=True,exist_ok=True)
        for cid,code in snippets.items():
            symbol='Example_'+cid.replace('-','_')
            assert code.count('struct ExampleView: View')==1
            code=code.replace('struct ExampleView: View','struct '+symbol+': View',1)
            (target/(symbol+'.swift')).write_text(code)
        (root/'Package.swift').write_text('''// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "SpanDocsExamples", platforms: [.iOS(.v16), .macOS(.v13)], products: [.library(name: "SpanDocsExamples", targets: ["SpanDocsExamples"])], dependencies: [.package(path: "..")], targets: [.target(name:"SpanDocsExamples",dependencies:[.product(name:"SpanUI",package:"swift")])])
''')
