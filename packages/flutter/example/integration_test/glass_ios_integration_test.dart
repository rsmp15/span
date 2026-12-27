import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:span/span.dart';
import '../test/glass_test.dart' as shared;
import 'package:span_example/main.dart' show componentTitle;

void main(){
  final binding=IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Real iOS simulator optical glass renderer and all 12 interactions',(tester)async{
    expect(defaultTargetPlatform,TargetPlatform.iOS);
    await tester.pumpWidget(const MaterialApp(home:SizedBox.shrink()));
    await tester.pump(const Duration(milliseconds:200));
    await tester.runAsync(initializeSpanGlass);
    final supported=spanGlassShaderSupported(),ready=spanGlassShadersReady();
    final tier=spanGlassQuality(forceLiquid:true);
    binding.reportData={'nativePlatform':'iOS simulator','shaderFilterSupported':supported,
      'shaderProgramsReady':ready,'actualTier':tier.name,
      'runtimeImpellerEnabled':supported,
      'physicalWidthPx':tester.view.physicalSize.width,'physicalHeightPx':tester.view.physicalSize.height,
      'devicePixelRatio':tester.view.devicePixelRatio,
      'captureMethod':'Native simulator app integration pointer/text events; host simctl display screenshots gated by actual OCR and pixel stability'};
    final probe=await tester.runAsync(()=>const MethodChannel('span.capture.renderer').invokeMapMethod<String,dynamic>('renderer'));
    binding.reportData!['nativeRendererProbe']=probe;
    expect(probe?['nativeMetalLayerPresent'],isTrue,reason:'Actual FlutterViewController has a CAMetalLayer');
    expect(probe?['metalDeviceName'],isNotEmpty,reason:'Actual native Metal device is attached');
    expect(supported,isTrue,reason:'Actual native renderer must support shader image filters');
    expect(ready,isTrue,reason:'All exact FluidGlass shader programs must load');
    expect(tier,GlassQuality.liquid,reason:'Actual renderer must allow optical tier');
    var sequence=0;
    Future<void> capture(String family,String phase) async {
      final route=family.replaceFirst('-joined','');
      final titleFinder=find.byKey(ValueKey('title/glass-$route'));
      final statusFinder=find.byKey(const ValueKey('glass-status'));
      expect(titleFinder,findsOneWidget);
      expect(statusFinder,findsOneWidget);
      final status=tester.widget<Text>(statusFinder).data!;
      await tester.pumpAndSettle(const Duration(milliseconds:100),EnginePhase.sendSemanticsUpdate,const Duration(seconds:10));
      // Wait for the actual native display, not merely a logical widget frame.
      final size=tester.view.physicalSize/tester.view.devicePixelRatio;
      List<double> normalized(Rect r)=>[r.left/size.width,r.top/size.height,r.right/size.width,r.bottom/size.height];
      final id=++sequence;
      final request={'sequence':id,'name':'glass-$family-$phase','title':componentTitle('glass-$route'),
        'status':status,'titleBounds':normalized(tester.getRect(titleFinder)),
        'statusBounds':normalized(tester.getRect(statusFinder)),'tier':'Optical glass'};
      final ack=await tester.runAsync(()async{
        final dir=Directory.systemTemp.path;
        final file=File('$dir/span-optical-capture-request.json');
        final pending=File('${file.path}.pending');
        await pending.writeAsString(jsonEncode(request),flush:true);
        await pending.rename(file.path);
        final reply=File('$dir/span-optical-capture-ack.json');
        final deadline=DateTime.now().add(const Duration(seconds:110));
        while(DateTime.now().isBefore(deadline)){
          if(await reply.exists()){
            final data=jsonDecode(await reply.readAsString()) as Map<String,dynamic>;
            if(data['sequence']==id)return data;
          }
          await Future<void>.delayed(const Duration(milliseconds:200));
        }
        throw StateError('Native display capture timed out: ${request['name']}');
      });
      expect(ack?['accepted'],isTrue,reason:'Native display gate: $ack');
    }
    await shared.verifyGlassInteractions(tester,onOpen:(family)async{
      expect(find.text('Optical glass'),findsOneWidget,reason:'$family renderer tier');
      await capture(family,'before');
    },onAfter:(family)async{
      expect(find.text('Optical glass'),findsOneWidget,reason:'$family renderer tier after interaction');
      await capture(family,'after');
    });
  });
}
