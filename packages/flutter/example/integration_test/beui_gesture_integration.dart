import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../../test/beui_gesture_test.dart' as shared;

void main(){
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('actual Android beUI gesture surfaces',shared.verifyGestures);
}
