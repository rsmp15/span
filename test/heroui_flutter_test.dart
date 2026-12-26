import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_flutter/src/tokens.dart';
void main() {
  test('semantic accent and dark surfaces match reference token conversion', () {
    expect(HeroTokens.light.accent, const Color(0xff0485f7));
    expect(HeroTokens.darkMode.background, const Color(0xff060607));
    expect(HeroTokens.light.surface, Colors.white);
  });
}
