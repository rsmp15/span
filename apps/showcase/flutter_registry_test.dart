// The embedded module compiles this exact componentDemos registry from the same
// checkout. Export real available IDs before constructing the RN host routes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:span_example/main.dart' show componentDemos;

void main() {
  test('export actual embedded Flutter component registry', () {
    final path = Platform.environment['SPAN_FLUTTER_REGISTRY'];
    expect(path, isNotNull);
    final ids = componentDemos.keys.toList()..sort();
    expect(ids, contains('button'));
    expect(ids, contains('motion-button'));
    expect(ids.length, ids.toSet().length);
    expect(ids.every((id) => RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$').hasMatch(id)), isTrue);
    File(path!).writeAsStringSync(jsonEncode(ids));
    print('Exported ${ids.length} actual Flutter componentDemos IDs');
  });
}
