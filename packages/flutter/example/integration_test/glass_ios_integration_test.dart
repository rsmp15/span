import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:span/span.dart';
import '../test/glass_test.dart' as shared;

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
      'captureMethod':'Native simulator app integration pointer/text events and integration native screenshots'};
    final probe=await tester.runAsync(()=>const MethodChannel('span.capture.renderer').invokeMapMethod<String,dynamic>('renderer'));
    binding.reportData!['nativeRendererProbe']=probe;
    expect(probe?['nativeMetalLayerPresent'],isTrue,reason:'Actual FlutterViewController has a CAMetalLayer');
    expect(probe?['metalDeviceName'],isNotEmpty,reason:'Actual native Metal device is attached');
    expect(supported,isTrue,reason:'Actual native renderer must support shader image filters');
    expect(ready,isTrue,reason:'All exact FluidGlass shader programs must load');
    expect(tier,GlassQuality.liquid,reason:'Actual renderer must allow optical tier');
    await shared.verifyGlassInteractions(tester,onOpen:(family)async{
      expect(find.text('Optical glass'),findsOneWidget,reason:'$family renderer tier');
      await binding.takeScreenshot('glass-$family-before');
    },onAfter:(family)async{
      expect(find.text('Optical glass'),findsOneWidget,reason:'$family renderer tier after interaction');
      await binding.takeScreenshot('glass-$family-after');
    });
  });
}
