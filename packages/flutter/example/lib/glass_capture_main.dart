import 'package:flutter/material.dart';
import 'package:span/span.dart';
import 'glass_demo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeSpanGlass();
  runApp(const MaterialApp(
  debugShowCheckedModeBanner: false,
  home: _Capture(),
));
}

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
      title: Text('glass-${glassFamilies[index]}'),
      actions: [
        IconButton(
          tooltip: 'Next glass demo',
          onPressed: index + 1 < glassFamilies.length
              ? () => setState(() => index++)
              : null,
          icon: const Icon(Icons.navigate_next),
        ),
      ],
    ),
    body: SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: GlassDemo(key: ValueKey(index), family: glassFamilies[index]),
    )),
  );
}
