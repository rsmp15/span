import 'package:flutter/material.dart';
import 'glass_demo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final route=WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  final requested=glassFamilies.indexOf(route.replaceFirst('/glass-',''));
  runApp(MaterialApp(debugShowCheckedModeBanner:false,initialRoute:'/',
    home:_Capture(initialIndex:requested<0?0:requested)));
}

class _Capture extends StatefulWidget {
  const _Capture({required this.initialIndex});
  final int initialIndex;
  @override
  State<_Capture> createState() => _CaptureState();
}

class _CaptureState extends State<_Capture> {
  late var index = widget.initialIndex;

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
