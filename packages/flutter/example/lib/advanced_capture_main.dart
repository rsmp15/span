import 'package:flutter/material.dart';
import 'advanced_demo.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: _Capture()));

class _Capture extends StatefulWidget {
  const _Capture();
  @override
  State<_Capture> createState() => _CaptureState();
}

class _CaptureState extends State<_Capture> {
  var index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(advancedFamilies[index]),
      actions: [IconButton(tooltip: 'Next advanced demo',
        onPressed: index + 1 < advancedFamilies.length ? () => setState(() => index++) : null,
        icon: const Icon(Icons.navigate_next))],
    ),
    body: SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SpanAdvancedDemo(key: ValueKey(index), family: advancedFamilies[index]),
    )),
  );
}
