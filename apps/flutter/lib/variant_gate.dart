import 'package:flutter/widgets.dart';

class SpanVariantScope extends InheritedWidget {
  const SpanVariantScope({super.key, required this.title, required super.child});
  final String? title;
  static SpanVariantScope? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SpanVariantScope>();
  @override
  bool updateShouldNotify(SpanVariantScope oldWidget) => oldWidget.title != title;
}

class SpanVariantGate extends StatelessWidget {
  const SpanVariantGate({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final active = SpanVariantScope.of(context)?.title;
    return active == null || active == title ? child : const SizedBox.shrink();
  }
}
