import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:span/span.dart';
import 'package:video_player/video_player.dart';
import 'generated/actions_demo.dart';
import 'generated/fields_demo.dart';
import 'generated/controls_demo.dart';
import 'generated/containers_demo.dart';
import 'generated/overlays_demo.dart';
import 'variant_gate.dart';

final demos = <String, WidgetBuilder>{
  ...actionsDemos(), ...fieldsDemos(), ...controlsDemos(),
  ...containersDemos(), ...overlaysDemos(),
  for (final family in spanMotionFamilies) 'motion-$family': (_) => SpanMotionFamily(family: family),
};
String titleOf(String value) => value.split('-').map((s) => s == 'otp' ? 'OTP' : s[0].toUpperCase() + s.substring(1)).join(' ');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final snippets = jsonDecode(await rootBundle.loadString('assets/snippets.json')) as Map<String,dynamic>;
  final variants = jsonDecode(await rootBundle.loadString('assets/variants.json')) as Map<String,dynamic>;
  final recordings = jsonDecode(await rootBundle.loadString('assets/recordings.json')) as Map<String,dynamic>;
  runApp(SpanShowcase(snippets: snippets, variants: variants, recordings: recordings));
}

class SpanSelections extends ChangeNotifier {
  ThemeMode mode = ThemeMode.system;
  String palette = 'Default';
  bool reduceMotion = false;
  void setMode(ThemeMode value) {mode=value;notifyListeners();}
  void setPalette(String value) {palette=value;notifyListeners();}
  void setMotion(bool value) {reduceMotion=value;notifyListeners();}
}

class SpanShowcase extends StatefulWidget {
  const SpanShowcase({super.key,required this.snippets,required this.variants,required this.recordings});
  final Map<String,dynamic> snippets,variants,recordings;
  @override State<SpanShowcase> createState()=>_SpanShowcaseState();
}
class _SpanShowcaseState extends State<SpanShowcase> {
  final choices=SpanSelections();
  @override void dispose(){ choices.dispose();super.dispose();}
  ThemeData _theme(Brightness brightness)=>spanTheme(brightness:brightness, palette:spanShowcasePalette(choices.palette,brightness));
  @override Widget build(BuildContext context) => ListenableBuilder(listenable: choices,builder:(_,__)=>MaterialApp(
    debugShowCheckedModeBanner:false,title:'Span',theme:_theme(Brightness.light),darkTheme:_theme(Brightness.dark),themeMode:choices.mode,
    builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:choices.reduceMotion||MediaQuery.of(context).disableAnimations),child:child!),
    home:HomePage(choices:choices,snippets:widget.snippets,variants:widget.variants,recordings:widget.recordings),
  ));
}

class HomePage extends StatelessWidget {
  const HomePage({super.key,required this.choices,required this.snippets,required this.variants,required this.recordings});
  final SpanSelections choices;
  final Map<String,dynamic> snippets,variants,recordings;
  Widget route(String component)=>ComponentPage(name:component,snippets:snippets,variants:variants,recordings:recordings,choices:choices);
  void open(BuildContext c,Widget page)=>Navigator.of(c).push(CupertinoPageRoute(builder:(_)=>page));
  @override Widget build(BuildContext context){
    final t=SpanTokens.of(context);
    return Scaffold(appBar:AppBar(centerTitle:true,leading:IconButton(key:const ValueKey('settings'),tooltip:'Open settings',onPressed:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(_)=>SettingsPanel(choices:choices)),icon:const Icon(CupertinoIcons.settings)),title:const Text('Span',style:TextStyle(fontWeight:FontWeight.w700,fontSize:26,letterSpacing:-1)),actions:[ThemeToggle(choices:choices)]),
      body:SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(16,20,16,20),children:[
        HomeCard(title:'Components',count:demos.length,footer:'Explore all components',onTap:()=>open(context,ComponentsPage(buildPage:route,choices:choices)),preview:Wrap(spacing:8,runSpacing:8,children:[SpanButton(label:'Button',onPressed:()=>open(context,route('button'))),SpanButton(label:'Secondary',variant:SpanButtonVariant.secondary,onPressed:()=>open(context,route('button'))),Icon(Icons.toggle_on,color:t.accent,size:32)])),
        const SizedBox(height:16),
        HomeCard(title:'Themes',count:4,footer:'Try different themes',onTap:()=>open(context,ThemesPage(choices:choices)),preview:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[for(final c in [const Color(0xff0485f7),const Color(0xffb783ec),const Color(0xff62c88f),const Color(0xff4aafe7)]) CircleAvatar(backgroundColor:c,radius:19)])),
        const SizedBox(height:16),
        HomeCard(title:'Showcases',count:6,footer:'View components in action',onTap:()=>open(context,ShowcasesPage(buildPage:route)),preview:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:150,height:14,decoration:BoxDecoration(color:t.surfaceTertiary,borderRadius:BorderRadius.circular(8))),const SizedBox(height:8),SpanButton(label:'Continue',onPressed:()=>open(context,ShowcasesPage(buildPage:route))) ])),
        const SizedBox(height:12),
        Text('Open source native component library. See Settings for attribution.',style:TextStyle(color:t.muted,fontSize:12)),
      ])));
  }
}
class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key,required this.choices});final SpanSelections choices;
  @override Widget build(BuildContext context)=>IconButton(tooltip:'Toggle theme',onPressed:()=>choices.setMode(Theme.of(context).brightness==Brightness.dark?ThemeMode.light:ThemeMode.dark),icon:Icon(Theme.of(context).brightness==Brightness.dark?CupertinoIcons.sun_max:CupertinoIcons.moon));
}
class HomeCard extends StatelessWidget {
  const HomeCard({super.key,required this.title,required this.count,required this.footer,required this.onTap,required this.preview});
  final String title,footer;final int count;final VoidCallback onTap;final Widget preview;
  @override Widget build(BuildContext context){
    final t=SpanTokens.of(context);
    return Material(color:t.surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(24),side:BorderSide(color:t.border)),child:InkWell(key:ValueKey('home/$title'),onTap:onTap,borderRadius:BorderRadius.circular(24),child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(title,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w600))),Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),decoration:BoxDecoration(color:t.fill,borderRadius:BorderRadius.circular(100)),child:Text('$count',style:TextStyle(color:t.foreground)))]),
      const SizedBox(height:16), Center(child:preview),const SizedBox(height:20),Row(children:[Expanded(child:Text(footer,style:TextStyle(fontSize:14,color:t.muted))),const Icon(CupertinoIcons.chevron_right,size:17)])]))));
  }
}

class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key,required this.buildPage,required this.choices});
  final Widget Function(String) buildPage;final SpanSelections choices;
  @override State<ComponentsPage> createState()=>_ComponentsPageState();
}
class _ComponentsPageState extends State<ComponentsPage> {
  String query='';
  @override Widget build(BuildContext context){
    final t=SpanTokens.of(context);
    final groups=<String,List<String>>{'Actions & display':actionsDemos().keys.toList(),'Form fields':fieldsDemos().keys.toList(),'Controls':controlsDemos().keys.toList(),'Layout & feedback':containersDemos().keys.toList(),'Overlays':overlaysDemos().keys.toList(),'Motion':demos.keys.where((x)=>x.startsWith('motion-')).toList()};
    final normalized=query.toLowerCase().replaceAll(' ','-');
    return Scaffold(appBar:AppBar(centerTitle:true,title:const Text('Components'),actions:[ThemeToggle(choices:widget.choices)]),body:SafeArea(child:Column(children:[
      Padding(padding:const EdgeInsets.all(16),child:CupertinoSearchTextField(key:const ValueKey('component-search'),placeholder:'Find component',onChanged:(v)=>setState(()=>query=v))),
      Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(16,0,16,24),children:[
        for(final group in groups.entries)if(group.value.any((x)=>x.contains(normalized)))...[
          Padding(padding:const EdgeInsets.fromLTRB(12,14,12,8),child:Text(group.key,style:TextStyle(color:t.muted,fontSize:13,fontWeight:FontWeight.w600))),
          Material(color:t.surface,borderRadius:BorderRadius.circular(24),child:Column(children:[
          for(final name in group.value.where((x)=>x.contains(normalized)))...[
            ListTile(key:ValueKey('nav/$name'),title:Text(titleOf(name)),trailing:Icon(CupertinoIcons.chevron_right,size:16,color:t.muted),onTap:()=>Navigator.push(context,CupertinoPageRoute(builder:(_)=>widget.buildPage(name)))),
            Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Divider(height:1,color:t.border)),
          ]
          ]))
        ],
      ]))
    ])));
  }
}

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key,required this.choices});final SpanSelections choices;
  @override Widget build(BuildContext context)=>ListenableBuilder(listenable:choices,builder:(_,__)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Settings',style:TextStyle(fontSize:22,fontWeight:FontWeight.w600)),
    const SizedBox(height:16), const Text('Appearance'),
    CupertinoSlidingSegmentedControl<ThemeMode>(groupValue:choices.mode,children:const{ThemeMode.system:Text('System'),ThemeMode.light:Text('Light'),ThemeMode.dark:Text('Dark')},onValueChanged:(v){if(v!=null)choices.setMode(v);}),
    SwitchListTile(title:const Text('Reduce motion'),subtitle:const Text('Disables page-switch animation; component effects may vary.'),value:choices.reduceMotion,onChanged:choices.setMotion),
    const Divider(),const Text('About Span',style:TextStyle(fontWeight:FontWeight.w600)),
    const Text('Open source. Component and showcase inspiration: HeroUI Native. Original source/license notices are retained in the Span repository.'),
    TextButton(onPressed:()=>showLicensePage(context:context,applicationName:'Span'),child:const Text('Open source licenses')),
  ]))));
}
class ThemesPage extends StatelessWidget {
  const ThemesPage({super.key,required this.choices});final SpanSelections choices;
  @override Widget build(BuildContext context)=>ListenableBuilder(listenable:choices,builder:(_,__)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('Themes'),actions:[ThemeToggle(choices:choices)]),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
    Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[for(final entry in const {'Default':[Color(0xff5da2e7),Color(0xff0900ff)],'Lavender':[Color(0xffef84f6),Color(0xff7b00ff)],'Mint':[Color(0xff52debe),Color(0xff208976)],'Sky':[Color(0xff5dd6e7),Color(0xff0062ff)]}.entries)
      InkWell(onTap:()=>choices.setPalette(entry.key),child:Column(children:[Container(width:64,height:64,padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:choices.palette==entry.key?SpanTokens.of(context).accent:Colors.transparent,width:2)),child:DecoratedBox(decoration:BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:entry.value)))),const SizedBox(height:6),Text(entry.key,style:const TextStyle(fontSize:12))]))]),
    const SizedBox(height:20),
    const Text('Theme preview',style:TextStyle(fontSize:21,fontWeight:FontWeight.w600)),
    for(final component in ['card','checkbox','radio-group','switch','input','button']) Padding(padding:const EdgeInsets.only(top:20),child:Builder(builder:demos[component]!)),
  ]))));
}
class ShowcasesPage extends StatelessWidget {
  const ShowcasesPage({super.key,required this.buildPage});final Widget Function(String) buildPage;
  @override Widget build(BuildContext context){
    final t=SpanTokens.of(context);
    final groups=<String,List<String>>{'Subscription plans':['bottom-sheet','tabs','control-field','button','chip'],'Model picker':['select','button','avatar'],'Recipe onboarding':['popover','avatar','button','separator'],'Task manager':['dialog','card','chip','radio-group','control-field','checkbox','button','avatar'],'Flexible trial':['switch','control-field','radio-group','button'],'Welcome onboarding':['button','card','separator']};
    return Scaffold(appBar:AppBar(title:const Text('Showcases')),body:ListView(padding:const EdgeInsets.all(20),children:[
      const Text('Component combinations',style:TextStyle(fontSize:25,fontWeight:FontWeight.w600)),Text('Interactive Span examples inspired by the original six showcase routes. These are original component compositions, not exact third-party branded screens.',style:TextStyle(color:t.muted)),const SizedBox(height:16),
      for(final group in groups.entries)Padding(padding:const EdgeInsets.only(bottom:12),child:Material(color:t.surface,borderRadius:BorderRadius.circular(24),child:ExpansionTile(title:Text(group.key),children:[for(final name in group.value)ListTile(title:Text(titleOf(name)),trailing:const Icon(CupertinoIcons.chevron_right,size:16),onTap:()=>Navigator.push(context,CupertinoPageRoute(builder:(_)=>buildPage(name))))])))
    ]));
  }
}

class ComponentPage extends StatefulWidget {
  const ComponentPage({super.key,required this.name,required this.snippets,required this.variants,required this.recordings,required this.choices});
  final String name; final Map<String,dynamic> snippets,variants,recordings;final SpanSelections choices;
  @override State<ComponentPage> createState()=>_ComponentPageState();
}
class _ComponentPageState extends State<ComponentPage> {
  String language='flutter';int current=0;bool codeOpen=false;
  final pager=PageController(keepPage:false);
  @override void dispose(){pager.dispose();super.dispose();}
  List<String> get labels=>['Complete example', ...((widget.variants[widget.name] as List?)?.cast<String>()??[])];
  Map? get snippet=>(widget.snippets[widget.name] as Map?)?[language] as Map?;
  String get code=>snippet?['code'] as String? ?? '';
  void change(int index){setState(()=>current=index);if(pager.hasClients){if(MediaQuery.disableAnimationsOf(context))pager.jumpToPage(index);else pager.animateToPage(index,duration:const Duration(milliseconds:240),curve:Curves.easeOutCubic);}}
  @override Widget build(BuildContext context){
    final t=SpanTokens.of(context);
    return Scaffold(appBar:AppBar(centerTitle:true,title:Text(titleOf(widget.name),key:ValueKey('title/${widget.name}')),actions:[ThemeToggle(choices:widget.choices)]),body:SafeArea(child:Column(children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:10),child:CupertinoSlidingSegmentedControl<String>(groupValue:language,children:const {'flutter':Text('Flutter',key:ValueKey('lang/flutter')),'kotlin':Text('Kotlin',key:ValueKey('lang/kotlin')),'swift':Text('Swift',key:ValueKey('lang/swift'))},onValueChanged:(v){if(v!=null)setState((){language=v;current=0;codeOpen=v!='flutter';});})),
      if(language=='flutter'&&!codeOpen)Expanded(child:PageView.builder(controller:pager,scrollDirection:Axis.vertical,physics:labels.length>1?const PageScrollPhysics():const NeverScrollableScrollPhysics(),itemCount:labels.length,onPageChanged:(v)=>setState(()=>current=v),itemBuilder:(context,index)=>SingleChildScrollView(key:ValueKey('page/${widget.name}/$index'),padding:const EdgeInsets.all(20),child:SpanVariantScope(title:index==0?null:labels[index],child:Builder(builder:demos[widget.name]!))))),
      if(language!='flutter'&&!codeOpen)Expanded(child:RecordingPanel(component:widget.name,language:language,recordings:widget.recordings)),
      if(codeOpen)Expanded(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[Expanded(child:Text('${titleOf(language)} source',style:const TextStyle(fontWeight:FontWeight.w600))),TextButton.icon(key:const ValueKey('copy-snippet'),onPressed:code.isEmpty?null:()async{await Clipboard.setData(ClipboardData(text:code));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Copied source')));},icon:const Icon(CupertinoIcons.doc_on_clipboard,size:16),label:const Text('Copy'))]),
        Expanded(child:DecoratedBox(decoration:BoxDecoration(color:t.surface,borderRadius:BorderRadius.circular(16),border:Border.all(color:t.border)),child:SingleChildScrollView(padding:const EdgeInsets.all(14),child:SelectableText(code.isEmpty?'Source unavailable for this component.':code,key:const ValueKey('snippet-body'),style:TextStyle(fontFamily:'monospace',fontSize:12,color:t.foreground))))),
        if(snippet?['source']!=null)Padding(padding:const EdgeInsets.only(top:8),child:SelectableText(snippet!['source'].toString(),style:TextStyle(color:t.muted,fontSize:10))),
      ]))),
      Padding(padding:const EdgeInsets.fromLTRB(16,8,16,12),child:Column(children:[
        if(language=='flutter'&&!codeOpen)Row(children:[Expanded(child:InkWell(key:const ValueKey('variant-picker'),borderRadius:BorderRadius.circular(24),onTap:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ct)=>ListView(shrinkWrap:true,children:[for(int i=0;i<labels.length;i++)ListTile(title:Text(labels[i]),trailing:i==current?const Icon(Icons.check):null,onTap:(){Navigator.pop(ct);change(i);})])),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:t.surface,borderRadius:BorderRadius.circular(24)),child:Row(children:[Expanded(child:Text(labels[current])),const Icon(CupertinoIcons.chevron_down,size:16)])))),const SizedBox(width:8),Text('${current+1}/${labels.length}',key:const ValueKey('variant-count'),style:TextStyle(color:t.muted))]),
        if(language=='flutter'&&!codeOpen&&labels.length>1)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Wrap(spacing:4,children:[for(int i=0;i<labels.length;i++)GestureDetector(onTap:()=>change(i),child:Container(width: i==current?15:5,height:5,decoration:BoxDecoration(color:i==current?t.accent:t.border,borderRadius:BorderRadius.circular(4))))])),
        SizedBox(width:double.infinity,child:SpanButton(key:const ValueKey('code-toggle'),label:codeOpen?'Show preview':'View code',variant:SpanButtonVariant.secondary,onPressed:()=>setState(()=>codeOpen=!codeOpen))),
      ])),
    ])));
  }
}
class RecordingPanel extends StatefulWidget {
  const RecordingPanel({super.key,required this.component,required this.language,required this.recordings});
  final String component,language;final Map<String,dynamic> recordings;
  @override State<RecordingPanel> createState()=>_RecordingPanelState();
}
class _RecordingPanelState extends State<RecordingPanel> {
  VideoPlayerController? controller;bool failed=false;
  Map? get recording {
    final framework=widget.language=='swift'?'swiftui':widget.language;
    for(final entry in (widget.recordings['videos'] as List? ?? [])){
      if(entry is Map&&entry['componentId']==widget.component&&entry['framework']==framework&&entry['sourceCommit']!=null&&entry['sourceRun']!=null)return entry;
    }
    return null;
  }
  @override void initState(){super.initState();_load();}
  @override void didUpdateWidget(RecordingPanel old){super.didUpdateWidget(old);if(old.language!=widget.language||old.component!=widget.component){controller?.dispose();controller=null;failed=false;_load();}}
  Future<void> _load()async{
    final base=widget.recordings['publicBaseUrl'];
    final file=recording?['file'];
    if(base is! String||file is! String||!base.startsWith('https://'))return;
    final c=VideoPlayerController.networkUrl(Uri.parse(base).resolve(file));controller=c;
    try{await c.initialize();if(mounted&&controller==c)setState((){});}catch(_){if(mounted&&controller==c)setState(()=>failed=true);}
  }
  @override void dispose(){controller?.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final c=controller;
    return Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text('${titleOf(widget.language)} native recording',style:const TextStyle(fontWeight:FontWeight.w600,fontSize:18)),
      const SizedBox(height:12),
      if(c!=null&&c.value.isInitialized)...[AspectRatio(aspectRatio:c.value.aspectRatio,child:VideoPlayer(c)),TextButton.icon(onPressed:()=>setState((){c.value.isPlaying?c.pause():c.play();}),icon:Icon(c.value.isPlaying?Icons.pause:Icons.play_arrow),label:Text(c.value.isPlaying?'Pause':'Play')),Text('Recorded on ${recording?['device']}')]
      else Text(failed?'Recording could not be loaded. The exact source remains available.':recording==null?'No verified recording yet. View the native source using View code.':'Recording metadata exists, but its public media URL is not available.',textAlign:TextAlign.center),
    ])));
  }
}
