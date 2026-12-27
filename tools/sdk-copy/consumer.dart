import 'package:flutter/material.dart';
import 'package:span/span.dart';
import 'FIRST_FILE.dart' as first;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // INITIALIZE
  runApp(consumer(FIRST_BUILDER));
}

Widget consumer(WidgetBuilder builder, {Key? copyKey}) => MaterialApp(
  theme: spanTheme(),
  home: Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: RepaintBoundary(
          key: copyKey,
          child: Builder(builder: builder),
        ),
      ),
    ),
  ),
);
