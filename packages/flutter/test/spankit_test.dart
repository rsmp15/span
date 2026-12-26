import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spankit/src/tokens.dart';
void main() {
  test('semantic accent and dark surfaces match reference token conversion', () {
    expect(SpanTokens.light.accent, const Color(0xff0485f7));
    expect(SpanTokens.darkMode.background, const Color(0xff060607));
    expect(SpanTokens.light.surface, Colors.white);
  });
}
