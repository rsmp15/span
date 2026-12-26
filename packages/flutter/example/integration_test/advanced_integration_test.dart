import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/advanced_test.dart' as shared;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('real device advanced interaction controls and motion', shared.verifyAdvancedInteractions);
}
