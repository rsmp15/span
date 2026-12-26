import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main()async{
  final out=Directory(Platform.environment['SPAN_IOS_GLASS_OUT']??'build/ios-glass-evidence');
  await out.create(recursive:true);
  await integrationDriver(
    onScreenshot:(name,image,[args])async{
      if(image.length<5000||image[0]!=0x89||image[1]!=0x50||image[2]!=0x4e||image[3]!=0x47)return false;
      await File('${out.path}/$name.png').writeAsBytes(image);
      return true;
    },
    responseDataCallback:(data)async{
      final metadata=Map<String,dynamic>.from(data??{})..remove('screenshots');
      await File('${out.path}/integration-result.json').writeAsString(const JsonEncoder.withIndent('  ').convert(metadata));
    },
    writeResponseOnFailure:true,
  );
}
