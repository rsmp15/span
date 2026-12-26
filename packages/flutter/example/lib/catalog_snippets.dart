// Generated from the immutable Span source snapshots referenced below.
// Usage examples are adaptations of the actual component demos, not pseudocode.
// Licensed Apache-2.0; see repository LICENSE and NOTICE.
enum CatalogLanguage { flutter, swift, kotlin }

class CatalogSnippet {
  const CatalogSnippet({required this.code, required this.source, this.details});
  final String code;
  final String source;
  final String? details;
}

const catalogSnippets = <String, Map<CatalogLanguage, CatalogSnippet>>{
  'accordion': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    _caption('Single selection'),
    SpanAccordion(
      defaultValues: const {'shipping'},
      items: [
        SpanAccordionItem(
          value: 'shipping',
          title: const Text('Shipping'),
          prefix: const Icon(Icons.local_shipping_outlined, size: 16),
          content: Text(
            'Your order ships within 2–3 business days.',
            style: TextStyle(color: SpanTokens.of(context).muted),
          ),
        ),
        const SpanAccordionItem(
          value: 'returns',
          title: Text('Returns'),
          content: Text('Returns accepted within 30 days.'),
        ),
        const SpanAccordionItem(
          value: 'disabled',
          title: Text('Disabled'),
          content: Text('Unavailable'),
          disabled: true,
        ),
      ],
    ),
    _caption('Surface · multiple selection'),
    SpanAccordion(
      variant: SpanAccordionVariant.surface,
      multiple: true,
      items: [
        const SpanAccordionItem(
          value: '1',
          title: Text('Shipping'),
          content: Text('Delivery information'),
        ),
        const SpanAccordionItem(
          value: '2',
          title: Text('Returns'),
          content: Text('Return policy'),
        ),
      ],
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

Widget _caption(String text) => Text(
  text,
  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L19-L63',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L19-L63',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var expanded=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanAccordion("What is Span?",expanded:$expanded) { SpanDescription("A cross-platform component system with native implementations.") }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L62-L63',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var dark by rememberSaveable{mutableStateOf(false)}
    var checked by rememberSaveable{mutableStateOf(false)}
    var open by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanAccordion("What is Span?",open,{open=it}){SpanDescription("One design system across native frameworks.")}
            SpanAccordion("Can I theme it?",checked,{checked=it}){SpanDescription("Switch between light and dark from the catalog.")}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L66-L69',
    ),
  },
  'alert': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _AlertDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _AlertDemo extends StatefulWidget {
  const _AlertDemo();
  @override
  State<_AlertDemo> createState() => _AlertDemoState();
}

class _AlertDemoState extends State<_AlertDemo> {
  bool visible = true;
  String? action;
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      const SpanAlert(
        title: 'New features available',
        description: 'Check out our latest updates including dark mode support and improved accessibility features.',
      ),
      const SpanAlert(
        title: 'Update available',
        description: 'A new version of the application is available. Please refresh to get the latest features and bug fixes.',
        status: SpanStatus.accent,
      ),
      const SpanAlert(
        title: 'Success',
        description: 'Your profile information has been updated. Review the changes in your account settings.',
        status: SpanStatus.success,
      ),
      const SpanAlert(
        title: 'Scheduled maintenance',
        description: 'Our services will be unavailable on Sunday, March 15th from 2:00 AM to 6:00 AM UTC for scheduled maintenance.',
        status: SpanStatus.warning,
      ),
      const SpanAlert(
        title: 'Unable to connect to server',
        description: 'Unable to connect to the server. Check your internet connection and try again.',
        status: SpanStatus.danger,
      ),
      SpanAlert(
        title: 'Update available',
        status: SpanStatus.accent,
        trailing: TextButton(
          onPressed: () => setState(() => action = 'Refreshed'),
          child: const Text('Refresh'),
        ),
      ),
      if (visible)
        SpanAlert(
          title: 'Profile updated successfully',
          status: SpanStatus.success,
          trailing: SpanOverlayClose(
            onPressed: () => setState(() => visible = false),
          ),
        ),
      if (!visible)
        _Action('Reset alert', () => setState(() => visible = true)),
      if (action != null) Text(action!),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L5',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L59-L117',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanAlert("Information",detail:"A message with context.")
            SpanAlert("Success",detail:"Your changes were saved.",color:.success)
            SpanAlert("Warning",detail:"Review before continuing.",color:.warning)
            SpanAlert("Error",detail:"Try again later.",color:.danger) { SpanButton("Retry",variant:.secondary) { count += 1 } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L64-L68',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanAlert("Information","Review this notice.",onDismiss={checked=true})
            if(!checked)SpanAlert("Success","Your changes were saved.",status=SpanStatus.Success,onDismiss={checked=true})
            SpanAlert("Warning","Check your details.",status=SpanStatus.Warning)
            SpanAlert("Error","Please try again.",status=SpanStatus.Danger)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L70-L75',
    ),
  },
  'avatar': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _AvatarDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

Widget _wrap(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 12,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

String _label(Enum value) =>
    value.name[0].toUpperCase() + value.name.substring(1);

class _AvatarDemo extends StatelessWidget {
  const _AvatarDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Sizes',
        _wrap([
          const SpanAvatar(size: SpanActionSize.sm),
          const SpanAvatar(fallback: 'MD'),
          const SpanAvatar(size: SpanActionSize.lg, fallback: 'LG'),
        ]),
      ),
      for (final variant in SpanAvatarVariant.values)
        _section(
          _label(variant),
          _wrap([
            for (final color in SpanActionColor.values)
              SpanAvatar(
                variant: variant,
                color: color,
                fallback: switch (color) {
                  SpanActionColor.accent => 'AC',
                  SpanActionColor.neutral => 'DF',
                  SpanActionColor.success => 'SC',
                  SpanActionColor.warning => 'WR',
                  _ => 'DG',
                },
              ),
          ]),
        ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L9',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L285-L320',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanFlowLayout { ForEach(SpanSize.allCases,id:\.self) { size in SpanAvatar(initials:"SP",size:size) }; ForEach(SpanColor.allCases,id:\.self) { color in SpanAvatar(initials:"SP",color:color,soft:true) } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L69-L70',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanAvatar("SP",size=SpanSize.Small);SpanAvatar("SP");SpanAvatar("SP",size=SpanSize.Large)}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L76',
    ),
  },
  'bottom-sheet': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SheetDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _SheetDemo extends StatelessWidget {
  const _SheetDemo();
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      _Action(
        'Basic bottom sheet',
        () => SpanBottomSheet.show<void>(
          context,
          builder: (ctx) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: SpanTokens.of(ctx).success
                      .withValues(alpha: .1),
                  child: Icon(
                    Icons.verified_user,
                    size: 40,
                    color: SpanTokens.of(ctx).success,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Center(child: SpanOverlayTitle('Keep yourself safe')),
              const SizedBox(height: 8),
              const Center(
                child: SpanOverlayDescription(
                  'Update your software to the latest version for better security and performance.',
                ),
              ),
              const SizedBox(height: 32),
              _Action('Update Now', () => Navigator.pop(ctx), primary: true),
              const SizedBox(height: 12),
              _Action('Later', () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
      _Action(
        'Scrollable with detents',
        () => SpanBottomSheet.show<void>(
          context,
          initialFraction: .5,
          minFraction: .3,
          builder: (ctx) => Column(
            children: [
              const SpanOverlayTitle('Scrollable with detents'),
              for (int i = 1; i <= 24; i++) ListTile(title: Text('Item $i')),
              _Action('Close', () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L6',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L118-L177',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var isPresented=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanBottomSheet(presented:$isPresented) { SpanButton("Open sheet") { isPresented = true } } content: { SpanText("Sheet content",type:.h3); SpanButton("Close") { isPresented = false; count += 1 } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L71-L72',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var open by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanButton({open=true}){Text("Open bottom sheet")};SpanBottomSheet(open,{open=false}){SpanText("Choose action");SpanButton({open=false}){Text("Done")}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L77',
    ),
  },
  'button': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _ButtonDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

Widget _wrap(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 12,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

String _label(Enum value) =>
    value.name[0].toUpperCase() + value.name.substring(1);

class _ButtonDemo extends StatefulWidget {
  const _ButtonDemo();
  @override
  State<_ButtonDemo> createState() => _ButtonDemoState();
}

class _ButtonDemoState extends State<_ButtonDemo> {
  int _presses = 0;
  void _press() => setState(() => _presses++);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Sizes',
        _wrap([
          for (final size in SpanActionSize.values)
            SpanButton(
              size: size,
              label: switch (size) {
                SpanActionSize.sm => 'Small Button',
                SpanActionSize.md => 'Medium Button',
                _ => 'Large Button',
              },
              onPressed: _press,
            ),
        ]),
      ),
      _section(
        'Variants',
        _wrap([
          for (final variant in SpanButtonVariant.values)
            SpanButton(
              variant: variant,
              label: variant == SpanButtonVariant.dangerSoft
                  ? 'Danger Soft'
                  : _label(variant),
              onPressed: _press,
            ),
        ]),
      ),
      _section(
        'Disabled',
        _wrap([
          SpanButton(
            label: 'Loading',
            leading: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            disabled: true,
            onPressed: _press,
          ),
          SpanButton(
            label: 'Access Denied',
            variant: SpanButtonVariant.tertiary,
            disabled: true,
            onPressed: _press,
          ),
        ]),
      ),
      _section(
        'Full width',
        SpanButton(
          label: 'Full Width Button',
          fullWidth: true,
          onPressed: _press,
        ),
      ),
      _section(
        'Icons',
        _wrap([
          SpanButton(
            label: 'Add Member',
            leading: const Icon(Icons.person_add),
            onPressed: _press,
          ),
          SpanButton(
            label: 'Download',
            variant: SpanButtonVariant.secondary,
            leading: const Icon(Icons.download),
            onPressed: _press,
          ),
          SpanButton(
            label: 'Delete',
            variant: SpanButtonVariant.danger,
            leading: const Icon(Icons.delete_outline),
            onPressed: _press,
          ),
          SpanButton(
            child: const Icon(Icons.add),
            isIconOnly: true,
            size: SpanActionSize.sm,
            semanticLabel: 'Add',
            onPressed: _press,
          ),
        ]),
      ),
      _section(
        'Press feedback',
        _wrap([
          for (final f in SpanFeedbackVariant.values)
            SpanButton(label: _label(f), feedbackVariant: f, onPressed: _press),
        ]),
      ),
      SpanDescription('Pressed: $_presses'),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L5',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L36-L146',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanFlowLayout { ForEach(SpanSize.allCases,id:\.self) { size in SpanButton(size.rawValue,size:size) { count += 1 } } }
            SpanFlowLayout { ForEach(SpanButtonVariant.allCases,id:\.self) { variant in SpanButton(variant.rawValue,variant:variant) { count += 1 } } }
            SpanButton("Disabled") { count += 1 }.disabled(true)
            SpanButton("Full width",fullWidth:true) { count += 1 }
            SpanButton(iconOnly:true,action:{count += 1}) { Image(systemName:"plus") }.accessibilityLabel("Add")
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L73-L78',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var enabled by rememberSaveable{mutableStateOf(true)}
    var count by rememberSaveable{mutableIntStateOf(0)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanVariant.entries.forEach{v->SpanButton({count++},variant=v){Text(v.name)}}
            SpanButton({count++},size=SpanSize.Small){Text("Small")}
            SpanButton({count++},size=SpanSize.Large){Text("Large")}
            SpanButton({},enabled=false){Text("Disabled")}
            SpanButton({},loading=true){Text("Loading")}
            SpanText("Clicks: "+count)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L78-L85',
    ),
  },
  'card': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    SpanCard(
      gap: 16,
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r'$450',
            style: TextStyle(
              color: Color(0xfff472b6),
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          SpanCardTitle('Living room Sofa'),
          SizedBox(height: 8),
          SpanCardDescription(
            'This sofa is perfect for modern tropical spaces, baroque inspired spaces.',
          ),
        ],
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: () =>
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Buy now'))),
            child: const Text('Buy now'),
          ),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Added to cart'))),
            child: const Text('Add to cart'),
          ),
        ],
      ),
    ),
    for (final variant in SpanSurfaceVariant.values)
      SpanCard(
        variant: variant,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SpanCardTitle(variant.name),
            const SpanCardDescription('A flexible card body.'),
          ],
        ),
      ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L64-L113',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L64-L113',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanCard(title:"Project",subtitle:"Manage your workspace") { SpanButton("Open project") { count += 1 } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L79-L80',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var count by rememberSaveable{mutableIntStateOf(0)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanCard(title="Design system",description="A card body and footer"){SpanText("Reusable content");SpanButton({count++}){Text("Action "+count)}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L86',
    ),
  },
  'checkbox': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _CheckboxDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

Widget _row(
  BuildContext c,
  String label,
  Widget control, {
  String? description,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: SpanTokens.of(c).foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (description != null)
              Text(
                description,
                style: TextStyle(fontSize: 14, color: SpanTokens.of(c).muted),
              ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      control,
    ],
  ),
);

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo();
  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool normal = true, secondary = false, invalid = true, custom = true;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic usage'),
      _row(
        c,
        'Receive notifications',
        SpanCheckbox(
          label: 'Receive notifications',
          isSelected: normal,
          onSelectedChange: (v) => setState(() => normal = v),
        ),
        description: 'Stay up to date with news and updates.',
      ),
      _row(
        c,
        'Accept terms',
        SpanCheckbox(
          label: 'Accept terms',
          variant: SpanControlVariant.secondary,
          isSelected: secondary,
          onSelectedChange: (v) => setState(() => secondary = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Invalid',
        SpanCheckbox(
          label: 'Invalid',
          isSelected: invalid,
          isInvalid: true,
          onSelectedChange: (v) => setState(() => invalid = v),
        ),
      ),
      _row(
        c,
        'Disabled',
        const SpanCheckbox(
          label: 'Disabled',
          isSelected: true,
          isDisabled: true,
        ),
      ),
      _heading(c, 'Custom indicator'),
      _row(
        c,
        'Favorite',
        SpanCheckbox(
          label: 'Favorite',
          isSelected: custom,
          indicator: const Icon(Icons.star, color: Colors.white, size: 18),
          onSelectedChange: (v) => setState(() => custom = v),
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L5',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L60-L127',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var checked=false
    @State private var expanded=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanCheckbox("Accept terms",checked:$checked)
            SpanCheckbox("Mixed",checked:$expanded,indeterminate:true)
            SpanCheckbox("Disabled",checked:$checked).disabled(true)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L81-L84',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var enabled by rememberSaveable{mutableStateOf(true)}
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanControlField("Accept terms", "Required"){SpanCheckbox(checked,{checked=it})};SpanCheckbox(false,{},enabled=false);SpanCheckbox(false,{checked=it},invalid=true)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L87',
    ),
  },
  'chip': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _ChipDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

Widget _wrap(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 12,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

String _label(Enum value) =>
    value.name[0].toUpperCase() + value.name.substring(1);

class _ChipDemo extends StatelessWidget {
  const _ChipDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Sizes',
        _wrap([
          const SpanChip(label: 'Small', size: SpanActionSize.sm),
          const SpanChip(label: 'Medium'),
          const SpanChip(label: 'Large', size: SpanActionSize.lg),
        ]),
      ),
      for (final variant in SpanChipVariant.values)
        _section(
          _label(variant),
          _wrap([
            for (final color in SpanActionColor.values)
              SpanChip(
                label: color == SpanActionColor.neutral
                    ? 'Default'
                    : _label(color),
                variant: variant,
                color: color,
              ),
          ]),
        ),
      _section(
        'Icons',
        _wrap([
          const SpanChip(
            label: 'Featured',
            leading: Icon(Icons.star_outline),
            variant: SpanChipVariant.tertiary,
          ),
          const SpanChip(
            label: 'New',
            color: SpanActionColor.success,
            variant: SpanChipVariant.secondary,
          ),
          const SpanChip(
            label: 'Premium',
            color: SpanActionColor.warning,
            variant: SpanChipVariant.soft,
          ),
        ]),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L10',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L321-L372',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(SpanChipVariant.allCases,id:\.self) { variant in
                SpanText(variant.rawValue,type:.h6)
                SpanFlowLayout { ForEach(SpanColor.allCases,id:\.self) { color in SpanChip(color.rawValue,variant:variant,color:color) } }
            }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L85-L89',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanStatus.entries.forEach{s->SpanChip(s.name,status=s)};if(!checked)SpanChip("Dismissible",onRemove={checked=true})
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L88',
    ),
  },
  'close-button': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _CloseDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

Widget _wrap(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 12,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

class _CloseDemo extends StatefulWidget {
  const _CloseDemo();
  @override
  State<_CloseDemo> createState() => _CloseDemoState();
}

class _CloseDemoState extends State<_CloseDemo> {
  bool visible = true;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Default & disabled',
        _wrap([
          SpanCloseButton(onPressed: () => setState(() => visible = false)),
          const SpanCloseButton(disabled: true),
          SpanCloseButton(
            iconSize: 22,
            iconColor: SpanTokens.of(context).danger,
            onPressed: () => setState(() => visible = false),
          ),
        ]),
      ),
      if (visible)
        Row(
          children: [
            const Expanded(child: SpanText('Dismissible message')),
            SpanCloseButton(onPressed: () => setState(() => visible = false)),
          ],
        ),
      SpanButton(
        label: visible ? 'Close message' : 'Restore message',
        onPressed: () => setState(() => visible = !visible),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L6',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L147-L185',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var expanded=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !expanded { SpanControlField("Dismiss this message") { SpanCloseButton { expanded=true;count += 1 } } }
            SpanButton("Restore",variant:.secondary) { expanded=false }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L90-L92',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            if(!checked)SpanCloseButton({checked=true});SpanButton({checked=false}){Text("Reset")}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L89',
    ),
  },
  'control-field': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _ControlDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

class _ControlDemo extends StatefulWidget {
  const _ControlDemo();
  @override
  State<_ControlDemo> createState() => _ControlDemoState();
}

class _ControlDemoState extends State<_ControlDemo> {
  bool notifications = true, biometric = false, terms = false;
  int radio = 0;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Switch variants', [
        SpanControlField(
          isSelected: notifications,
          variant: SpanControlFieldVariant.switchControl,
          onSelectedChange: (v) => setState(() => notifications = v),
          children: [
            const SpanLabel('Two-factor authentication'),
            _description(
              context,
              'Add an extra layer of security to your account.',
            ),
          ],
        ),
        SpanControlField(
          isSelected: biometric,
          variant: SpanControlFieldVariant.switchControl,
          onSelectedChange: (v) => setState(() => biometric = v),
          children: [
            const SpanLabel('Biometric authentication'),
            _description(context, 'Use Face ID or fingerprint to sign in.'),
          ],
        ),
      ]),
      _section(context, 'Checkbox and radio variants', [
        SpanControlField(
          isSelected: terms,
          indicatorFirst: true,
          isRequired: true,
          isInvalid: !terms,
          onSelectedChange: (v) => setState(() => terms = v),
          children: [
            const SpanLabel('Accept terms'),
            const SpanFieldError('You must accept the terms'),
          ],
        ),
        for (var i = 0; i < 2; i++)
          SpanControlField(
            isSelected: radio == i,
            indicatorFirst: true,
            variant: SpanControlFieldVariant.radio,
            onSelectedChange: (_) => setState(() => radio = i),
            children: [SpanLabel('Option ${i + 1}')],
          ),
        const SpanControlField(
          isSelected: true,
          isDisabled: true,
          variant: SpanControlFieldVariant.switchControl,
          children: [SpanLabel('Disabled selection')],
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L9',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L287-L353',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var checked=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanControlField("Notifications",description:"Allow updates") { SpanSwitch(value:$checked) }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L93-L94',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanControlField("Notifications","Manage notifications"){SpanSwitch(checked,{checked=it})}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L90',
    ),
  },
  'description': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _DescriptionDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

class _DescriptionDemo extends StatefulWidget {
  const _DescriptionDemo();
  @override
  State<_DescriptionDemo> createState() => _DescriptionDemoState();
}

class _DescriptionDemoState extends State<_DescriptionDemo> {
  String value = '';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Email',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'Email'),
              onChanged: (v) => setState(() => value = v),
            ),
            SpanDescription(
              value.isNotEmpty && !value.contains('@')
                  ? 'Enter a valid email address.'
                  : 'We’ll never share your email.',
              isInsideField: true,
              isInvalid: value.isNotEmpty && !value.contains('@'),
            ),
          ],
        ),
      ),
      _section(
        'States',
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SpanDescription('This field is optional.'),
            SpanDescription('Invalid password.', isInvalid: true),
            SpanDescription('Disabled field.', isDisabled: true),
          ],
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L13',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L500-L546',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanDescription("Optional description")
            SpanDescription("This value is invalid",invalid:true)
            SpanDescription("Disabled field",disabled:true)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L95-L98',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanLabel("Email address");SpanDescription("We will never share your email.")
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L91',
    ),
  },
  'dialog': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _DialogDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _DialogDemo extends StatelessWidget {
  const _DialogDemo();
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      _Action(
        'Basic dialog',
        () => SpanDialog.show<void>(
          context,
          builder: (ctx) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: SpanTokens.of(ctx).fill,
                    child: Icon(
                      Icons.save_outlined,
                      size: 16,
                      color: SpanTokens.of(ctx).warning,
                    ),
                  ),
                  const Spacer(),
                  const SpanOverlayClose(),
                ],
              ),
              const SizedBox(height: 16),
              const SpanOverlayTitle('Low Disk Space'),
              const SizedBox(height: 6),
              const SpanOverlayDescription(
                'You are running low on disk space. Delete unnecessary files to free up space.',
              ),
              const SizedBox(height: 32),
              Align(
                alignment: Alignment.centerRight,
                child: _Action('Confirm', () => Navigator.pop(ctx)),
              ),
            ],
          ),
        ),
      ),
      _Action(
        'Dialog with blur backdrop',
        () => SpanDialog.show<void>(
          context,
          blur: true,
          builder: (ctx) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SpanOverlayTitle('Delete product'),
              const SpanOverlayDescription(
                'Are you sure you want to delete this product? This action cannot be undone.',
              ),
              const SizedBox(height: 32),
              _Action('Delete', () => Navigator.pop(ctx), primary: true),
              const SizedBox(height: 12),
              _Action('Cancel', () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L7',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L178-L245',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var isPresented=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanDialog("Delete item?",presented:$isPresented) { SpanButton("Open dialog") { isPresented=true } } content: { SpanDescription("This action cannot be undone."); SpanButton("Delete",variant:.danger) { count += 1;isPresented=false } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L99-L100',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var open by rememberSaveable{mutableStateOf(false)}
    var count by rememberSaveable{mutableIntStateOf(0)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanButton({open=true}){Text("Open dialog")};SpanDialog(open,{open=false},"Confirm deletion","This is an example.",onConfirm={open=false;count++});SpanText("Confirmed: "+count)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L92',
    ),
  },
  'field-error': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _ErrorDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

Widget _field(
  BuildContext context,
  String label,
  Widget input, {
  String? description,
  String? error,
  bool requiredField = false,
  bool disabled = false,
  bool invalid = false,
}) => SpanTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    SpanLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) SpanFieldError(error),
  ],
);

class _ErrorDemo extends StatefulWidget {
  const _ErrorDemo();
  @override
  State<_ErrorDemo> createState() => _ErrorDemoState();
}

class _ErrorDemoState extends State<_ErrorDemo> {
  bool invalid = true;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Validation feedback', [
        SpanTextField(
          isInvalid: invalid,
          isRequired: true,
          children: [
            const SpanLabel('Username', isInvalid: false),
            SpanInput(
              placeholder: 'Enter username',
              initialValue: 'taken',
              onChanged: (v) => setState(() => invalid = v == 'taken'),
            ),
            const SpanFieldError('Username is already taken'),
          ],
        ),
        FilledButton(
          onPressed: () => setState(() => invalid = !invalid),
          child: const Text('Toggle validation error'),
        ),
      ]),
      _section(context, 'Multiple errors', [
        _field(
          context,
          'Create Password',
          const SpanInput(
            obscureText: true,
            placeholder: 'Enter your password',
          ),
          invalid: true,
          error: 'Must contain at least 8 characters',
        ),
        _field(
          context,
          'Email Address',
          const SpanInput(initialValue: 'user@example'),
          invalid: true,
          error: 'Please enter a valid email address',
        ),
        _field(
          context,
          'Phone Number',
          const SpanInput(initialValue: '+1 (555) 000-0000'),
          invalid: true,
          error: 'Invalid phone number',
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L10',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L354-L414',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanFieldError("This field is required.")
            SpanFieldError("")
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L101-L103',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanInput(text,{text=it},placeholder="Required",invalid=text.isBlank());if(text.isBlank())SpanFieldError("Please enter a value")
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L93',
    ),
  },
  'glass-view': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    const Text('On iOS, blur. On Android, the opaque theme fallback.'),
    SizedBox(
      height: 180,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xff0284c7), Color(0xfff472b6)],
                ),
              ),
            ),
          ),
          const Center(
            child: SizedBox(
              width: 220,
              height: 90,
              child: SpanGlassView(child: Center(child: Text('Glass content'))),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(
      height: 80,
      child: SpanGlassView(
        forceFallbackColor: true,
        child: Center(child: Text('Forced fallback')),
      ),
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L210-L243',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L210-L243',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ZStack { LinearGradient(colors:[.blue,.purple],startPoint:.topLeading,endPoint:.bottomTrailing); SpanGlassView { SpanText("Frosted glass",type:.h4) }.padding(28) }.frame(height:160).clipShape(RoundedRectangle(cornerRadius:20))
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L104-L105',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Box(Modifier.fillMaxWidth().background(SpanTheme.colors.accent).padding(16.dp)){SpanGlassView{SpanText("Translucent surface")}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L94',
    ),
  },
  'input': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _InputDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

Widget _field(
  BuildContext context,
  String label,
  Widget input, {
  String? description,
  String? error,
  bool requiredField = false,
  bool disabled = false,
  bool invalid = false,
}) => SpanTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    SpanLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) SpanFieldError(error),
  ],
);

class _InputDemo extends StatelessWidget {
  const _InputDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Basic', [
        const SpanInput(
          placeholder: 'Enter your email',
          keyboardType: TextInputType.emailAddress,
        ),
      ]),
      _section(context, 'With label and description', [
        _field(
          context,
          'Email',
          const SpanInput(
            placeholder: 'Enter your email',
            keyboardType: TextInputType.emailAddress,
          ),
          description: 'We will never share your email address.',
        ),
      ]),
      _section(context, 'Variants', [
        _field(
          context,
          'Primary Variant',
          const SpanInput(placeholder: 'Primary style input'),
          description: 'Default variant with primary styling',
        ),
        _field(
          context,
          'Secondary Variant',
          const SpanInput(
            placeholder: 'Secondary style input',
            variant: SpanFieldVariant.secondary,
          ),
          description: 'Secondary variant for surfaces',
        ),
      ]),
      _section(context, 'States', [
        _field(
          context,
          'Email',
          const SpanInput(placeholder: 'Enter your email'),
          requiredField: true,
        ),
        _field(
          context,
          'Disabled',
          const SpanInput(
            initialValue: 'Read only value',
            placeholder: 'Cannot edit',
          ),
          disabled: true,
        ),
        _field(
          context,
          'Invalid',
          const SpanInput(
            initialValue: 'invalid-email',
            placeholder: 'Enter your email',
          ),
          invalid: true,
          error: 'Please enter a valid email address',
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L5',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L63-L133',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var text=""
    @State private var code=""
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanInput("Enter your name",text:$text)
            SpanInput("Password",text:$code,secure:true)
            SpanInput("Disabled",text:$text).disabled(true)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L106-L109',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanInput(text,{text=it},placeholder="Enter text")
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L95',
    ),
  },
  'input-group': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _GroupDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

Widget _field(
  BuildContext context,
  String label,
  Widget input, {
  String? description,
  String? error,
  bool requiredField = false,
  bool disabled = false,
  bool invalid = false,
}) => SpanTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    SpanLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) SpanFieldError(error),
  ],
);

class _GroupDemo extends StatefulWidget {
  const _GroupDemo();
  @override
  State<_GroupDemo> createState() => _GroupDemoState();
}

class _GroupDemoState extends State<_GroupDemo> {
  bool obscure = true;
  @override
  Widget build(BuildContext context) {
    final muted = SpanTokens.of(context).muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(context, 'Password', [
          SpanInputGroup(
            placeholder: 'Enter your password',
            obscureText: obscure,
            prefix: Icon(Icons.lock_outline, color: muted, size: 19),
            suffix: IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: muted,
                size: 19,
              ),
              tooltip: obscure ? 'Show password' : 'Hide password',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minHeight: 40, minWidth: 32),
              onPressed: () => setState(() => obscure = !obscure),
            ),
          ),
        ]),
        _section(context, 'Prefix and suffix', [
          SpanInputGroup(
            placeholder: 'Username',
            prefix: Text('@', style: TextStyle(color: muted, fontSize: 16)),
          ),
          SpanInputGroup(
            placeholder: '4242 4242 4242 4242',
            keyboardType: TextInputType.number,
            prefix: Icon(Icons.credit_card, color: muted, size: 20),
          ),
          SpanInputGroup(
            placeholder: 'Search products...',
            suffix: Icon(Icons.search, color: muted, size: 20),
          ),
          SpanInputGroup(
            placeholder: 'example.com',
            suffix: Text('.com', style: TextStyle(color: muted)),
          ),
        ]),
        _section(context, 'Phone number', [
          _field(
            context,
            'Phone number',
            SpanInputGroup(
              placeholder: '(555) 000-0000',
              keyboardType: TextInputType.phone,
              prefix: Text('+1', style: TextStyle(color: muted)),
            ),
            requiredField: true,
            description: 'Enter a valid phone number',
          ),
        ]),
      ],
    );
  }
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L6',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L134-L204',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var text=""
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanInputGroup("Email address",text:$text) { Image(systemName:"envelope") } suffix: { SpanCloseButton { text="" } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L110-L111',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanInputGroup(text,{text=it},placeholder="Your username",prefix={SpanText("@")},suffix={SpanText(".com")})
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L96',
    ),
  },
  'input-otp': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _OtpDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

class _OtpDemo extends StatefulWidget {
  const _OtpDemo();
  @override
  State<_OtpDemo> createState() => _OtpDemoState();
}

class _OtpDemoState extends State<_OtpDemo> {
  String completed = '';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Verify account', [
        const SpanLabel('Verify account'),
        _description(context, 'Enter the 6-digit verification code'),
        SpanInputOTP(
          maxLength: 6,
          separatorAfter: 3,
          onComplete: (v) => setState(() => completed = v),
        ),
        if (completed.isNotEmpty)
          _description(context, 'Completed: $completed'),
      ]),
      _section(context, 'Enter your PIN', [const SpanInputOTP(maxLength: 4)]),
      _section(context, 'Placeholder and disabled', [
        const SpanInputOTP(
          maxLength: 6,
          placeholder: '------',
          separatorAfter: 3,
          variant: SpanFieldVariant.secondary,
        ),
        const SpanLabel('Disabled', isDisabled: true),
        const SpanInputOTP(maxLength: 6, isDisabled: true, separatorAfter: 3),
      ]),
      _section(context, 'Invalid', [
        const SpanLabel('Enter verification code', isInvalid: true),
        const SpanInputOTP(maxLength: 6, separatorAfter: 3, isInvalid: true),
        const SpanFieldError('Invalid verification code', isInvalid: true),
      ]),
      _section(context, 'Letters only', [
        SpanInputOTP(
          maxLength: 6,
          separatorAfter: 3,
          keyboardType: TextInputType.text,
          pattern: RegExp(r'[a-zA-Z]'),
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L7',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L205-L255',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var code=""
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanInputOTP(code:$code)
            SpanDescription("Digits entered: " + String(code.count)).accessibilityIdentifier("otp-count")
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L112-L114',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanInputOtp(text,{text=it})
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L97',
    ),
  },
  'label': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _LabelDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

Widget _field(
  BuildContext context,
  String label,
  Widget input, {
  String? description,
  String? error,
  bool requiredField = false,
  bool disabled = false,
  bool invalid = false,
}) => SpanTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    SpanLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) SpanFieldError(error),
  ],
);

class _LabelDemo extends StatelessWidget {
  const _LabelDemo();
  @override
  Widget build(BuildContext context) => _section(context, 'Label states', [
    _field(
      context,
      'Username',
      const SpanInput(placeholder: 'Choose a username'),
    ),
    _field(
      context,
      'Password',
      const SpanInput(placeholder: 'Create a password', obscureText: true),
      requiredField: true,
    ),
    _field(
      context,
      'Confirm password',
      const SpanInput(placeholder: 'Confirm your password', obscureText: true),
      invalid: true,
      error: 'Passwords do not match',
    ),
    _field(
      context,
      'Subscription plan',
      const SpanInput(initialValue: 'Premium'),
      disabled: true,
    ),
  ]);
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L8',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L256-L286',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanLabel("Name")
            SpanLabel("Email",required:true)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L115-L117',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanLabel("Name",required=true);SpanInput(text,{text=it},placeholder="Full name")
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L98',
    ),
  },
  'link-button': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _LinkDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

class _LinkDemo extends StatefulWidget {
  const _LinkDemo();
  @override
  State<_LinkDemo> createState() => _LinkDemoState();
}

class _LinkDemoState extends State<_LinkDemo> {
  String message = 'No link selected';
  bool agreed = false;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Inline links',
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            const SpanText('I agree to the', type: SpanTextType.bodySm),
            SpanLinkButton(
              label: 'Terms',
              underline: true,
              color: SpanTokens.of(context).accent,
              onPressed: () => setState(() => message = 'Terms selected'),
            ),
            const SpanText('and', type: SpanTextType.bodySm),
            SpanLinkButton(
              label: 'Privacy Policy',
              underline: true,
              color: SpanTokens.of(context).accent,
              onPressed: () =>
                  setState(() => message = 'Privacy Policy selected'),
            ),
          ],
        ),
      ),
      CheckboxListTile(
        value: agreed,
        onChanged: (v) => setState(() => agreed = v ?? false),
        title: const Text('I agree'),
      ),
      SpanButton(
        label: 'Sign up',
        disabled: !agreed,
        onPressed: () => setState(() => message = 'Signed up'),
      ),
      const SizedBox(height: 8),
      SpanDescription(message),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L7',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L186-L238',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanLinkButton("Terms",underline:true) { count += 1 }
            SpanLinkButton("Privacy policy") { count += 1 }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L118-L120',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var count by rememberSaveable{mutableIntStateOf(0)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanLinkButton("Open resource",{count++});SpanText("Clicks: "+count)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L99',
    ),
  },
  'list-group': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    _caption('Account'),
    SpanListGroup(
      dividers: true,
      children: [
        SpanListGroupItem(
          title: 'Personal Info',
          description: 'Name, email, phone number',
          prefix: const Icon(Icons.person_outline, size: 20),
          onTap: () =>
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Personal Info'))),
        ),
        SpanListGroupItem(
          title: 'Payment Methods',
          description: 'Visa ending in 4829',
          prefix: const Icon(Icons.credit_card, size: 20),
          onTap: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Payment Methods'))),
        ),
      ],
    ),
    _caption('Preferences'),
    const SpanListGroup(
      dividers: true,
      children: [
        SpanListGroupItem(
          title: 'Appearance',
          description: 'Theme, font size, display',
          prefix: Icon(Icons.palette_outlined, size: 20),
        ),
        SpanListGroupItem(
          title: 'Notifications',
          prefix: Icon(Icons.notifications_outlined, size: 20),
          enabled: false,
        ),
      ],
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

Widget _caption(String text) => Text(
  text,
  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L114-L152',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L114-L152',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanListGroup { SpanListRow("Account",icon:"person") { count += 1 }; SpanSeparator(); SpanListRow("Settings",icon:"gearshape") { count += 1 } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L121-L122',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var selection by rememberSaveable{mutableStateOf("standard")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanListGroup(options,onItemClick={selection=it});SpanText("Selected: "+selection)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L100',
    ),
  },
  'menu': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _MenuDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _MenuDemo extends StatefulWidget {
  const _MenuDemo();
  @override
  State<_MenuDemo> createState() => _MenuDemoState();
}

class _MenuDemoState extends State<_MenuDemo> {
  bool bottom = false;
  String selection = 'None';
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      SwitchListTile(
        title: const Text('BottomSheet'),
        subtitle: const Text('Toggle bottom sheet presentation'),
        value: bottom,
        onChanged: (v) => setState(() => bottom = v),
      ),
      Builder(
        builder: (anchor) => _Action('Actions', () async {
          final result = await SpanMenu.show<String>(
            anchor,
            label: 'Actions',
            dangerLabel: 'Danger zone',
            presentation: bottom
                ? SpanOverlayPresentation.bottomSheet
                : SpanOverlayPresentation.popover,
            items: const [
              SpanMenuItem(
                value: 'New file',
                title: 'New file',
                description: 'Create a new file',
                icon: Icons.add_box_outlined,
              ),
              SpanMenuItem(
                value: 'Copy link',
                title: 'Copy link',
                description: 'Copy the file link',
                icon: Icons.copy_outlined,
              ),
              SpanMenuItem(
                value: 'Edit file',
                title: 'Edit file',
                description: 'Make changes to the file',
                icon: Icons.edit_outlined,
              ),
              SpanMenuItem(value: 'Export', title: 'Export', enabled: false),
              SpanMenuItem(
                value: 'Delete file',
                title: 'Delete file',
                description: 'Move to trash',
                icon: Icons.delete_outline,
                danger: true,
              ),
            ],
          );
          if (mounted && result != null) setState(() => selection = result);
        }),
      ),
      Text('Selected: $selection'),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L8',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L246-L309',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanMenu { Button("Edit") { count += 1 }; Button("Delete",role:.destructive) { count += 1 } } label: { SpanText("Show menu") }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L123-L124',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var open by rememberSaveable{mutableStateOf(false)}
    var selection by rememberSaveable{mutableStateOf("standard")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Box{SpanButton({open=true}){Text("Open menu")};SpanMenu(open,{open=false},options,{selection=it})};SpanText("Selected: "+selection)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L101',
    ),
  },
  'popover': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _PopoverDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _PopoverDemo extends StatelessWidget {
  const _PopoverDemo();
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      Builder(
        builder: (anchor) => _Action(
          'Did you know?',
          () => SpanPopover.show<void>(
            anchor,
            width: 320,
            placement: SpanPlacement.top,
            estimatedHeight: 250,
            arrow: true,
            builder: (ctx) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: SpanTokens.of(ctx).warning
                          .withValues(alpha: .15),
                      child: Icon(
                        Icons.rocket_launch,
                        color: SpanTokens.of(ctx).warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: SpanOverlayTitle('Fun Fact!')),
                    const SpanOverlayClose(),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'The first computer bug was an actual moth found trapped in a Harvard Mark II computer in 1947. Grace Hopper taped it to the log book with the note "First actual case of bug being found."',
                ),
                const SizedBox(height: 16),
                Text(
                  'Tech History',
                  style: TextStyle(
                    fontSize: 12,
                    color: SpanTokens.of(ctx).muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Builder(
        builder: (anchor) => _Action(
          'More Options',
          () => SpanPopover.show<void>(
            anchor,
            presentation: SpanOverlayPresentation.bottomSheet,
            builder: (ctx) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SpanOverlayTitle('More Options'),
                const SpanOverlayDescription('Choose an action'),
                const SizedBox(height: 16),
                _Action('Dismiss', () => Navigator.pop(ctx)),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L10',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L368-L440',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var isPresented=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanPopover(presented:$isPresented) { SpanButton("Show popover") { isPresented=true } } content: { SpanText("Popover content"); SpanButton("Dismiss") { isPresented=false;count += 1 } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L125-L126',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var open by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Box{SpanButton({open=true}){Text("Show details")};SpanPopover(open,{open=false}){SpanDescription("Anchored details");TextButton({open=false}){Text("Close")}}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L102',
    ),
  },
  'portal': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _PortalDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _PortalDemo extends StatefulWidget {
  const _PortalDemo();
  @override
  State<_PortalDemo> createState() => _PortalDemoState();
}

class _PortalDemoState extends State<_PortalDemo> {
  OverlayEntry? entry;
  void close() {
    entry?.remove();
    entry = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    entry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      _Action('Open portal', () {
        if (entry != null) return;
        entry = SpanPortal.show(
          context,
          (ctx) => Positioned(
            top: MediaQuery.paddingOf(ctx).top + 16,
            left: 20,
            right: 20,
            child: Material(
              type: MaterialType.transparency,
              child: SpanAlert(
                title: 'Portal content',
                description: 'Rendered above the route',
                trailing: SpanOverlayClose(onPressed: close),
              ),
            ),
          ),
        );
        setState(() {});
      }),
      Text(entry != null ? 'Portal opened' : 'Portal closed'),
      _Action('Close portal', close),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L12',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L502-L550',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var isPresented=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanPortal(shown:$isPresented) { SpanButton("Show overlay") { isPresented=true }.frame(height:160) } overlay: { SpanSurface { SpanText("Portal overlay"); SpanButton("Close") { isPresented=false;count += 1 } }.padding(12) }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L127-L128',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var open by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanButton({open=true}){Text("Open portal")};SpanPortal(open,{open=false}){SpanCard(title="Portal content"){SpanButton({open=false}){Text("Close")}}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L103',
    ),
  },
  'pressable-feedback': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _FeedbackDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

class _FeedbackDemo extends StatefulWidget {
  const _FeedbackDemo();
  @override
  State<_FeedbackDemo> createState() => _FeedbackDemoState();
}

class _FeedbackDemoState extends State<_FeedbackDemo> {
  int count = 0;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Press feedback',
        Column(
          children: [
            for (final variant in SpanFeedbackVariant.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SpanPressableFeedback(
                  variant: variant,
                  onPressed: () => setState(() => count++),
                  child: Ink(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: SpanTokens.of(context).surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.touch_app_outlined),
                        const SizedBox(width: 12),
                        Expanded(child: Text(variant.name)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      SpanDescription('Pressed: $count'),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L8',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L239-L284',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(SpanFeedback.allCases,id:\.self) { feedback in SpanPressableFeedback(feedback:feedback,action:{count += 1}) { SpanSurface { SpanText(feedback.rawValue) } } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L129-L130',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var count by rememberSaveable{mutableIntStateOf(0)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanPressableFeedback({count++}){SpanCard(title="Press me")};SpanText("Clicks: "+count)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L104',
    ),
  },
  'radio': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _RadioDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

Widget _row(
  BuildContext c,
  String label,
  Widget control, {
  String? description,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: SpanTokens.of(c).foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (description != null)
              Text(
                description,
                style: TextStyle(fontSize: 14, color: SpanTokens.of(c).muted),
              ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      control,
    ],
  ),
);

class _RadioDemo extends StatefulWidget {
  const _RadioDemo();
  @override
  State<_RadioDemo> createState() => _RadioDemoState();
}

class _RadioDemoState extends State<_RadioDemo> {
  bool normal = true, secondary = false, invalid = true;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic usage'),
      _row(
        c,
        'Primary',
        SpanRadio(
          label: 'Primary',
          isSelected: normal,
          onSelectedChange: (v) => setState(() => normal = v),
        ),
      ),
      _row(
        c,
        'Secondary',
        SpanRadio(
          label: 'Secondary',
          isSelected: secondary,
          variant: SpanControlVariant.secondary,
          onSelectedChange: (v) => setState(() => secondary = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Invalid',
        SpanRadio(
          label: 'Invalid',
          isSelected: invalid,
          isInvalid: true,
          onSelectedChange: (v) => setState(() => invalid = v),
        ),
      ),
      _row(
        c,
        'Disabled',
        const SpanRadio(label: 'Disabled', isSelected: true, isDisabled: true),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L6',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L128-L179',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var checked=false
    @State private var selected="News"
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanRadio("Option A",selected:checked) { checked=true;count += 1 }
            SpanRadio("Option B",selected:!checked) { checked=false;count += 1 }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L131-L133',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var enabled by rememberSaveable{mutableStateOf(true)}
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanRadio(checked,{checked=!checked});SpanRadio(false,{},enabled=false);SpanRadio(true,{},invalid=true)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L105',
    ),
  },
  'radio-group': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _RadioGroupDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

class _RadioGroupDemo extends StatefulWidget {
  const _RadioGroupDemo();
  @override
  State<_RadioGroupDemo> createState() => _RadioGroupDemoState();
}

class _RadioGroupDemoState extends State<_RadioGroupDemo> {
  String shipping = 'standard', plan = 'basic';
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Shipping options'),
      SpanRadioGroup<String>(
        value: shipping,
        variant: SpanControlVariant.secondary,
        indicatorAtStart: true,
        options: const [
          SpanRadioOption(
            'standard',
            'Standard shipping',
            description: 'Arrives in 5–7 business days',
          ),
          SpanRadioOption(
            'express',
            'Express shipping',
            description: 'Arrives in 2–3 business days',
          ),
          SpanRadioOption(
            'overnight',
            'Overnight shipping',
            description: 'Next business day',
          ),
        ],
        onValueChange: (v) => setState(() => shipping = v),
      ),
      _heading(c, 'States'),
      SpanRadioGroup<String>(
        value: plan,
        variant: SpanControlVariant.secondary,
        isInvalid: plan == 'enterprise',
        options: const [
          SpanRadioOption('basic', 'Basic', isInvalid: false),
          SpanRadioOption('enterprise', 'Enterprise'),
          SpanRadioOption('pro', 'Pro', isDisabled: true),
        ],
        onValueChange: (v) => setState(() => plan = v),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L7',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L180-L231',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var selected="News"
    @State private var options: Set<String> = ["news"]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanRadioGroup(options:["News","Travel","Gaming"],selection:$selected)
            SpanDescription("Selected: " + selected)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L134-L136',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var selection by rememberSaveable{mutableStateOf("standard")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanRadioGroup(options,selection,{selection=it})
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L106',
    ),
  },
  'scroll-shadow': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    _caption('Vertical'),
    SizedBox(
      height: 250,
      child: SpanScrollShadow(
        child: ListView(
          children: [
            for (var i = 1; i <= 20; i++)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Scroll item $i'),
              ),
          ],
        ),
      ),
    ),
    _caption('Horizontal'),
    SizedBox(
      height: 100,
      child: SpanScrollShadow(
        orientation: Axis.horizontal,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 1; i <= 12; i++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: SpanSurface(child: Center(child: Text('Item $i'))),
              ),
          ],
        ),
      ),
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

Widget _caption(String text) => Text(
  text,
  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L269-L302',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L269-L302',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanScrollShadow { VStack(spacing:8) { ForEach(0..<16) { n in SpanSurface { SpanText("Item " + String(n+1)) } } } }.frame(height:240)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L137-L138',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanScrollShadow{repeat(15){SpanText("Row "+it,Modifier.padding(12.dp));SpanSeparator()}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L107',
    ),
  },
  'search-field': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SearchDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

class _SearchDemo extends StatelessWidget {
  const _SearchDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Basic', [
        const SpanSearchField(),
        const SpanSearchField(showSearchIcon: false),
        const SpanSearchField(
          label: 'Find products',
          description: 'Search by name, category, or SKU',
        ),
      ]),
      _section(context, 'States and custom icons', [
        const SpanSearchField(
          label: 'Active search',
          description: 'Type to search',
        ),
        const SpanSearchField(
          label: 'Search users',
          isInvalid: true,
          error: 'Enter a valid search term',
          initialValue: '?',
        ),
        const SpanSearchField(
          label: 'Search',
          searchIcon: Text('🔎'),
          description: 'Uses a custom search emoji icon',
        ),
        const SpanSearchField(
          label: 'Disabled search',
          initialValue: 'Previous query',
          isDisabled: true,
          description: 'Search is temporarily unavailable',
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L11',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L415-L455',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var text=""
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanSearchField(text:$text)
            SpanDescription("Search: " + text)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L139-L141',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanSearchField(text,{text=it});options.filter{it.label.contains(text,ignoreCase=true)}.forEach{SpanText(it.label)}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L108',
    ),
  },
  'select': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SelectDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

class _SelectDemo extends StatefulWidget {
  const _SelectDemo();
  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  String? single, bottom, dialog;
  List<String> states = [];
  static const opts = [
    SpanSelectOption('ca', 'California'),
    SpanSelectOption('ny', 'New York'),
    SpanSelectOption('tx', 'Texas'),
    SpanSelectOption('wa', 'Washington'),
    SpanSelectOption('fl', 'Florida'),
  ];
  static const countries = [
    SpanSelectOption('us', 'United States', description: 'North America'),
    SpanSelectOption('in', 'India', description: 'Asia'),
    SpanSelectOption('de', 'Germany', description: 'Europe'),
  ];
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Single select'),
      SpanSelect<String>(
        options: opts,
        value: single,
        onValueChange: (v) => setState(() => single = v),
        placeholder: 'Select a state',
        listLabel: 'States',
      ),
      _heading(c, 'Multiple select'),
      SpanSelect<String>(
        options: opts,
        values: states,
        onValuesChange: (v) => setState(() => states = v),
        selectionModeMultiple: true,
        placeholder: 'Select states',
        listLabel: 'States',
      ),
      _heading(c, 'Presentation'),
      SpanSelect<String>(
        options: countries,
        value: bottom,
        onValueChange: (v) => setState(() => bottom = v),
        presentation: SpanSelectPresentation.bottomSheet,
        placeholder: 'Bottom sheet',
      ),
      const SizedBox(height: 12),
      SpanSelect<String>(
        options: countries,
        value: dialog,
        onValueChange: (v) => setState(() => dialog = v),
        presentation: SpanSelectPresentation.dialog,
        placeholder: 'Dialog',
      ),
      _heading(c, 'Disabled'),
      const SpanSelect<String>(
        options: opts,
        isDisabled: true,
        placeholder: 'Disabled',
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L10',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L349-L416',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var selected="News"
    @State private var options: Set<String> = ["news"]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanSelect(options:["News","Travel","Gaming"],selection:$selected)
            SpanDescription("Selected: " + selected)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L142-L144',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var selection by rememberSaveable{mutableStateOf("standard")}
    var selectedItems by remember{mutableStateOf(setOf<String>())}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanSelect(options,selectedItems,{selectedItems=it},multiple=true);SpanSelect(options,setOf(selection),{selection=it.firstOrNull().orEmpty()},presentation=SpanSelectPresentation.Dialog);SpanSelect(options,setOf(selection),{selection=it.firstOrNull().orEmpty()},presentation=SpanSelectPresentation.BottomSheet)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L109',
    ),
  },
  'separator': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    SpanSurface(
      variant: SpanSurfaceVariant.secondary,
      child: _column([
        const Text(
          'Span',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const Text('A modern React Native component library.'),
        const SpanSeparator(),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Text('Components'),
            SpanSeparator(orientation: Axis.vertical, length: 20),
            Text('Themes'),
            SpanSeparator(orientation: Axis.vertical, length: 20),
            Text('Examples'),
          ],
        ),
      ]),
    ),
    _caption('Thin (default)'),
    const SpanSeparator(),
    _caption('Thick'),
    const SpanSeparator(thick: true),
    _caption('Custom thickness (3)'),
    const SpanSeparator(thickness: 3),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

Widget _caption(String text) => Text(
  text,
  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L181-L209',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L181-L209',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanText("Above"); SpanSeparator(); SpanText("Below")
            HStack { SpanText("Left"); SpanSeparator(vertical:true); SpanText("Right") }.frame(height:48)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L145-L147',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanText("Section A");SpanSeparator();SpanText("Section B");Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanText("One");SpanSeparator(vertical=true);SpanText("Two")}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L110',
    ),
  },
  'skeleton': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SkeletonDemo();

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

class _SkeletonDemo extends StatefulWidget {
  const _SkeletonDemo({this.group = false});
  final bool group;
  @override
  State<_SkeletonDemo> createState() => _SkeletonDemoState();
}

class _SkeletonDemoState extends State<_SkeletonDemo> {
  bool loading = true;
  SpanSkeletonVariant variant = SpanSkeletonVariant.shimmer;
  @override
  Widget build(BuildContext context) => _column([
    SwitchListTile(
      title: const Text('Loading'),
      subtitle: const Text('Toggle skeleton loading state'),
      value: loading,
      onChanged: (v) => setState(() => loading = v),
    ),
    Wrap(
      spacing: 8,
      children: [
        for (final v in SpanSkeletonVariant.values)
          ChoiceChip(
            label: Text(v.name),
            selected: variant == v,
            onSelected: (_) => setState(() => variant = v),
          ),
      ],
    ),
    if (widget.group)
      SpanSkeletonGroup(
        isLoading: loading,
        variant: variant,
        isSkeletonOnly: true,
        child: const Row(
          children: [
            SpanSkeleton(width: 48, height: 48),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SpanSkeleton(height: 16),
                  SizedBox(height: 6),
                  SpanSkeleton(width: 160, height: 12),
                ],
              ),
            ),
          ],
        ),
      )
    else
      SpanSkeleton(
        isLoading: loading,
        variant: variant,
        height: 80,
        child: const Center(child: Text('Loaded Content')),
      ),
    if (widget.group && !loading) const Text('Loaded Content'),
  ]);
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L303',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L346-L407',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanSkeleton(height:90,radius:20); SpanSkeleton(); SpanSkeleton(width:160)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L148-L149',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanSkeleton(Modifier.fillMaxWidth(),height=40.dp,animated=!checked);SpanButton({checked=!checked}){Text("Toggle animation")}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L111',
    ),
  },
  'skeleton-group': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SkeletonDemo(group: true);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

class _SkeletonDemo extends StatefulWidget {
  const _SkeletonDemo({this.group = false});
  final bool group;
  @override
  State<_SkeletonDemo> createState() => _SkeletonDemoState();
}

class _SkeletonDemoState extends State<_SkeletonDemo> {
  bool loading = true;
  SpanSkeletonVariant variant = SpanSkeletonVariant.shimmer;
  @override
  Widget build(BuildContext context) => _column([
    SwitchListTile(
      title: const Text('Loading'),
      subtitle: const Text('Toggle skeleton loading state'),
      value: loading,
      onChanged: (v) => setState(() => loading = v),
    ),
    Wrap(
      spacing: 8,
      children: [
        for (final v in SpanSkeletonVariant.values)
          ChoiceChip(
            label: Text(v.name),
            selected: variant == v,
            onSelected: (_) => setState(() => variant = v),
          ),
      ],
    ),
    if (widget.group)
      SpanSkeletonGroup(
        isLoading: loading,
        variant: variant,
        isSkeletonOnly: true,
        child: const Row(
          children: [
            SpanSkeleton(width: 48, height: 48),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SpanSkeleton(height: 16),
                  SizedBox(height: 6),
                  SpanSkeleton(width: 160, height: 12),
                ],
              ),
            ),
          ],
        ),
      )
    else
      SpanSkeleton(
        isLoading: loading,
        variant: variant,
        height: 80,
        child: const Center(child: Text('Loaded Content')),
      ),
    if (widget.group && !loading) const Text('Loaded Content'),
  ]);
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L304',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L346-L407',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var loading=true
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanSkeletonGroup(loading:loading) { SpanCard(title:"Loaded") { SpanDescription("Content is ready") } }
            SpanButton("Toggle loading") { loading.toggle() }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L150-L152',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanSkeletonGroup()
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L112',
    ),
  },
  'slider': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SliderDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

class _SliderDemo extends StatelessWidget {
  const _SliderDemo();
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic'),
      const SpanSlider(label: 'Volume', defaultValue: 30),
      _heading(c, 'Vertical'),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          SpanSlider(defaultValue: 30, orientation: Axis.vertical),
          SpanSlider(defaultValue: 50, orientation: Axis.vertical),
          SpanSlider(defaultValue: 70, orientation: Axis.vertical),
        ],
      ),
      _heading(c, 'Range'),
      SpanSlider(
        label: 'Discount',
        defaultValues: const [.2, .75],
        minValue: 0,
        maxValue: 1,
        step: .01,
        formatValue: (v) => '${(v * 100).round()}%',
      ),
      const SizedBox(height: 16),
      SpanSlider(
        label: 'Price',
        defaultValues: const [200, 800],
        maxValue: 1000,
        step: 50,
        formatValue: (v) => '\$${v.round()}',
      ),
      const SizedBox(height: 16),
      const SpanSlider(
        label: 'Age',
        defaultValues: [25, 45],
        minValue: 18,
        maxValue: 65,
      ),
      _heading(c, 'Disabled'),
      const SpanSlider(defaultValue: 40, isDisabled: true, label: 'Volume'),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L9',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L302-L348',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var slider=40.0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanSlider(value:$slider)
            SpanText(String(Int(slider)))
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L153-L155',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var amount by rememberSaveable{mutableFloatStateOf(30f)}
    var range by remember{mutableStateOf(20f..75f)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanText("Volume "+amount.toInt());SpanSlider(amount,{amount=it});SpanRangeSlider(range,{range=it})
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L113',
    ),
  },
  'spinner': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    _caption('Sizes'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SpanSpinner(size: SpanSpinnerSize.sm),
        SpanSpinner(),
        SpanSpinner(size: SpanSpinnerSize.lg),
      ],
    ),
    _caption('Colors'),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final color in SpanSpinnerColor.values) SpanSpinner(color: color),
      ],
    ),
    _caption('Custom colors'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SpanSpinner(customColor: Color(0xff8b5cf6)),
        SpanSpinner(customColor: Color(0xffec4899)),
        SpanSpinner(customColor: Color(0xff10b981)),
      ],
    ),
    _caption('Custom content'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SpanSpinner(speed: .7, child: Icon(Icons.refresh)),
        SpanSpinner(
          size: SpanSpinnerSize.lg,
          speed: .7,
          child: Center(child: Text('?')),
        ),
      ],
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);

Widget _caption(String text) => Text(
  text,
  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L305-L343',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L305-L343',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing:20) { ForEach(SpanSize.allCases,id:\.self) { size in SpanSpinner(size:size) }; SpanSpinner(color:.success) }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L156-L157',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanSpinner(size=16.dp);SpanSpinner();SpanSpinner(size=40.dp)}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L114',
    ),
  },
  'sub-menu': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SubMenuDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _SubMenuDemo extends StatefulWidget {
  const _SubMenuDemo();
  @override
  State<_SubMenuDemo> createState() => _SubMenuDemoState();
}

class _SubMenuDemoState extends State<_SubMenuDemo> {
  String selected = 'System';
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      Builder(
        builder: (anchor) => _Action(
          'Preferences',
          () => SpanPopover.show<void>(
            anchor,
            width: 260,
            estimatedHeight: 360,
            builder: (ctx) => StatefulBuilder(
              builder: (_, setInner) => Column(
                children: [
                  SpanSubMenu<String>(
                    title: 'Appearance',
                    icon: Icons.palette_outlined,
                    items: [
                      for (final item in ['Light', 'Dark', 'System'])
                        SpanMenuItem(
                          value: item,
                          title: item,
                          selected: selected == item,
                        ),
                    ],
                    onSelected: (v) {
                      setState(() => selected = v);
                      setInner(() {});
                    },
                  ),
                  const SpanSubMenu<String>(
                    title: 'Notifications',
                    icon: Icons.notifications_none,
                    items: [],
                    enabled: false,
                    onSelected: _ignore,
                  ),
                  const SpanOverlayClose(),
                ],
              ),
            ),
          ),
        ),
      ),
      Text('Selected: $selected'),
    ],
  );
}

void _ignore(String _) {}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L9',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L310-L367',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanMenu { SpanSubMenu("Move to") { Button("Archive") { count += 1 }; Button("Inbox") { count += 1 } } } label: { SpanText("Options") }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L158-L159',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var open by rememberSaveable{mutableStateOf(false)}
    var selection by rememberSaveable{mutableStateOf("standard")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanSubMenu("Share",open,{open=it},options,{selection=it});SpanText(selection)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L115',
    ),
  },
  'surface': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    for (final variant in SpanSurfaceVariant.values)
      SpanSurface(
        variant: variant,
        border: variant == SpanSurfaceVariant.transparent
            ? Border.all(color: SpanTokens.of(context).border)
            : null,
        child: _column([
          const Text(
            'Surface Content',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(
            'This is a ${variant.name} surface variant.',
            style: TextStyle(color: SpanTokens.of(context).muted),
          ),
        ]),
      ),
    const SpanSurface(
      child: SpanSurface(
        variant: SpanSurfaceVariant.secondary,
        child: SpanSurface(
          variant: SpanSurfaceVariant.tertiary,
          child: Text('Nested surfaces'),
        ),
      ),
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L153-L180',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L153-L180',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(1...3,id:\.self) { level in SpanSurface(level:level) { SpanText("Surface " + String(level)) } }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L160-L161',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanSurfaceVariant.entries.forEach{v->SpanSurface(Modifier.fillMaxWidth(),variant=v){SpanText(v.name,Modifier.padding(16.dp))}}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L116',
    ),
  },
  'switch': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _SwitchDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

Widget _row(
  BuildContext c,
  String label,
  Widget control, {
  String? description,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: SpanTokens.of(c).foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (description != null)
              Text(
                description,
                style: TextStyle(fontSize: 14, color: SpanTokens.of(c).muted),
              ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      control,
    ],
  ),
);

class _SwitchDemo extends StatefulWidget {
  const _SwitchDemo();
  @override
  State<_SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<_SwitchDemo> {
  bool notifications = true, wifi = false, custom = true;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic usage'),
      _row(
        c,
        'Push notifications',
        SpanSwitch(
          label: 'Push notifications',
          isSelected: notifications,
          onSelectedChange: (v) => setState(() => notifications = v),
        ),
        description: 'Receive alerts for updates.',
      ),
      _row(
        c,
        'Wi-Fi',
        SpanSwitch(
          label: 'Wi-Fi',
          isSelected: wifi,
          onSelectedChange: (v) => setState(() => wifi = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Disabled on',
        const SpanSwitch(
          isSelected: true,
          isDisabled: true,
          label: 'Disabled on',
        ),
      ),
      _row(
        c,
        'Disabled off',
        const SpanSwitch(
          isSelected: false,
          isDisabled: true,
          label: 'Disabled off',
        ),
      ),
      _heading(c, 'Custom styles'),
      _row(
        c,
        'Appearance',
        SpanSwitch(
          label: 'Appearance',
          isSelected: custom,
          thumb: Icon(
            custom ? Icons.sunny : Icons.nights_stay,
            size: 12,
            color: SpanTokens.of(c).accent,
          ),
          onSelectedChange: (v) => setState(() => custom = v),
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L8',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L232-L301',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var checked=false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanSwitch("Enabled",value:$checked); SpanDescription(checked ? "On" : "Off")
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L162-L163',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var enabled by rememberSaveable{mutableStateOf(true)}
    var checked by rememberSaveable{mutableStateOf(false)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanControlField("Airplane mode"){SpanSwitch(checked,{checked=it})};SpanSwitch(true,{},enabled=false)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L117',
    ),
  },
  'tabs': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _TabsDemo();

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);

Widget _row(
  BuildContext c,
  String label,
  Widget control, {
  String? description,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: SpanTokens.of(c).foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (description != null)
              Text(
                description,
                style: TextStyle(fontSize: 14, color: SpanTokens.of(c).muted),
              ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      control,
    ],
  ),
);

class _TabsDemo extends StatefulWidget {
  const _TabsDemo();
  @override
  State<_TabsDemo> createState() => _TabsDemoState();
}

class _TabsDemoState extends State<_TabsDemo> {
  String primary = 'general', secondary = 'appearance';
  bool sidebar = true, status = false;
  List<SpanTab<String>> _tabs(BuildContext c) => [
    SpanTab(
      'general',
      'General',
      Column(
        children: [
          _row(
            c,
            'Show sidebar',
            SpanSwitch(
              isSelected: sidebar,
              onSelectedChange: (v) => setState(() => sidebar = v),
            ),
          ),
          _row(
            c,
            'Show status bar',
            SpanCheckbox(
              isSelected: status,
              onSelectedChange: (v) => setState(() => status = v),
            ),
          ),
        ],
      ),
    ),
    const SpanTab(
      'appearance',
      'Appearance',
      Padding(
        padding: EdgeInsets.all(16),
        child: Text('Customize your appearance.'),
      ),
    ),
    const SpanTab(
      'notifications',
      'Notifications',
      Padding(
        padding: EdgeInsets.all(16),
        child: Text('Manage account activity and mentions.'),
      ),
    ),
    const SpanTab(
      'profile',
      'Profile',
      Padding(padding: EdgeInsets.all(16), child: Text('Update your profile.')),
    ),
  ];
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Primary'),
      SpanTabs<String>(
        value: primary,
        tabs: _tabs(c),
        onValueChange: (v) => setState(() => primary = v),
      ),
      _heading(c, 'Secondary'),
      SpanTabs<String>(
        value: secondary,
        tabs: _tabs(c),
        variant: SpanControlVariant.secondary,
        onValueChange: (v) => setState(() => secondary = v),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L11',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/controls_demo.dart#L417-L493',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var selected="News"
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanTabs(tabs:["News","Travel","Gaming"],selected:$selected); SpanCard(title:selected) { SpanDescription("Selected tab content") }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L164-L165',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var selection by rememberSaveable{mutableStateOf("standard")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            val tabs=listOf(SpanTab("standard","General"),SpanTab("appearance","Appearance"),SpanTab("profile","Profile"))
            SpanTabs(tabs,selection,{selection=it}){SpanText("Tab: "+it)}
            SpanTabs(tabs,selection,{selection=it},secondary=true){SpanDescription("Panel: "+it)}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L118-L122',
    ),
  },
  'tag-group': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _TagDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

String _label(Enum value) =>
    value.name[0].toUpperCase() + value.name.substring(1);

class _TagDemo extends StatefulWidget {
  const _TagDemo();
  @override
  State<_TagDemo> createState() => _TagDemoState();
}

class _TagDemoState extends State<_TagDemo> {
  final tags = const [
    SpanTag('news', 'News'),
    SpanTag('travel', 'Travel'),
    SpanTag('gaming', 'Gaming'),
  ];
  Set<String> selected = {'news'};
  Set<String> multiple = {'gaming'};
  List<SpanTag> removable = [
    const SpanTag('news', 'News'),
    const SpanTag('travel', 'Travel'),
    const SpanTag('gaming', 'Gaming'),
  ];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Single selection',
        SpanTagGroup(
          tags: tags,
          mode: SpanTagSelectionMode.single,
          selected: selected,
          onSelectionChanged: (v) => setState(() => selected = v),
        ),
      ),
      _section(
        'Surface · multiple selection',
        SpanTagGroup(
          tags: tags,
          variant: SpanTagVariant.surface,
          selected: multiple,
          onSelectionChanged: (v) => setState(() => multiple = v),
        ),
      ),
      for (final size in SpanActionSize.values)
        _section(
          _label(size),
          SpanTagGroup(
            tags: tags,
            size: size,
            selected: selected,
            onSelectionChanged: (v) => setState(() => selected = v),
          ),
        ),
      _section(
        'Removable',
        SpanTagGroup(
          tags: removable,
          onRemove: (id) =>
              setState(() => removable.removeWhere((t) => t.id == id)),
        ),
      ),
      SpanButton(
        label: 'Reset',
        variant: SpanButtonVariant.secondary,
        onPressed: () => setState(() => removable = [...tags]),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L11',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L373-L440',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var selected="News"
    @State private var options: Set<String> = ["news"]
    @State private var tags=[SpanTag("news",title:"News"),SpanTag("travel",title:"Travel"),SpanTag("gaming",title:"Gaming")]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanTagGroup(tags:tags,selected:$options,onRemove:{ id in tags.removeAll { $0.id == id };options.remove(id) })
            SpanButton("Reset tags",variant:.secondary) { tags=[SpanTag("news",title:"News"),SpanTag("travel",title:"Travel"),SpanTag("gaming",title:"Gaming")];options=["news"] }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L166-L168',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var tags by remember{mutableStateOf(listOf("Design","Kotlin","Compose"))}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanTagGroup(tags,onRemove={tags=tags-it});SpanButton({tags=tags+("Tag "+tags.size)}){Text("Add tag")}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L123',
    ),
  },
  'text': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _TextDemo();

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanText(title, type: SpanTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);

String _label(Enum value) =>
    value.name[0].toUpperCase() + value.name.substring(1);

class _TextDemo extends StatelessWidget {
  const _TextDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Typography',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final type in SpanTextType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SpanText(
                  type == SpanTextType.code
                      ? 'const message = "Hello";'
                      : _label(type),
                  type: type,
                ),
              ),
          ],
        ),
      ),
      _section(
        'Text colors & weights',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SpanText('Muted text', muted: true),
            for (final weight in [
              FontWeight.w400,
              FontWeight.w500,
              FontWeight.w600,
              FontWeight.w700,
            ])
              SpanText('Weight ${weight.value}', weight: weight),
          ],
        ),
      ),
      _section(
        'Alignment',
        const Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: SpanText('Centered', align: TextAlign.center),
            ),
            SizedBox(
              width: double.infinity,
              child: SpanText('End aligned', align: TextAlign.end),
            ),
          ],
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L12',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/actions_demo.dart#L441-L499',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(SpanTextType.allCases,id:\.self) { type in SpanText(type.rawValue,type:type) }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L169-L170',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanText("Heading",size=24);SpanText("Body");SpanDescription("Muted supporting text")
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L124',
    ),
  },
  'text-area': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _AreaDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

Widget _field(
  BuildContext context,
  String label,
  Widget input, {
  String? description,
  String? error,
  bool requiredField = false,
  bool disabled = false,
  bool invalid = false,
}) => SpanTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    SpanLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) SpanFieldError(error),
  ],
);

class _AreaDemo extends StatelessWidget {
  const _AreaDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Basic', [
        const SpanTextArea(placeholder: 'Enter your message'),
        _field(
          context,
          'Message',
          const SpanTextArea(placeholder: 'Enter your message here...'),
          description: 'Tell us what you think.',
        ),
      ]),
      _section(context, 'Variants', [
        _field(
          context,
          'Primary Variant',
          const SpanTextArea(placeholder: 'Primary style text area'),
        ),
        _field(
          context,
          'Secondary Variant',
          const SpanTextArea(
            placeholder: 'Secondary style text area',
            variant: SpanFieldVariant.secondary,
          ),
        ),
      ]),
      _section(context, 'States', [
        _field(
          context,
          'Disabled',
          const SpanTextArea(
            initialValue: 'Read only message',
            placeholder: 'Cannot edit',
          ),
          disabled: true,
        ),
        _field(
          context,
          'Invalid',
          const SpanTextArea(placeholder: 'Enter your message'),
          invalid: true,
          error: 'Message is required',
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L12',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L456-L507',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var text=""
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanTextArea("Enter a message",text:$text);SpanDescription(String(text.count) + " characters")
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L171-L172',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanTextArea(text,{text=it},placeholder="Write a message")
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L125',
    ),
  },
  'text-field': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _TextFieldDemo();

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: SpanTokens.of(context).foreground,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (final child in children) ...[child, const SizedBox(height: 12)],
        const SizedBox(height: 12),
      ],
    );

Widget _description(BuildContext context, String text) => Padding(
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
  child: Text(
    text,
    style: TextStyle(color: SpanTokens.of(context).muted, fontSize: 14),
  ),
);

Widget _field(
  BuildContext context,
  String label,
  Widget input, {
  String? description,
  String? error,
  bool requiredField = false,
  bool disabled = false,
  bool invalid = false,
}) => SpanTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    SpanLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) SpanFieldError(error),
  ],
);

class _TextFieldDemo extends StatefulWidget {
  const _TextFieldDemo();
  @override
  State<_TextFieldDemo> createState() => _TextFieldDemoState();
}

class _TextFieldDemoState extends State<_TextFieldDemo> {
  bool invalid = true;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'With labels and validation', [
        _field(
          context,
          'Email',
          const SpanInput(
            placeholder: 'Enter your email',
            keyboardType: TextInputType.emailAddress,
          ),
          requiredField: true,
          description: 'Enter your email address.',
        ),
        _field(
          context,
          'Password',
          const SpanInput(
            placeholder: 'Enter your password',
            obscureText: true,
          ),
          requiredField: true,
        ),
        _field(
          context,
          'Account ID',
          const SpanInput(initialValue: 'ACC-2024-12345'),
          description: 'Your unique account identifier',
        ),
        _field(
          context,
          'User Role',
          const SpanInput(initialValue: 'Administrator'),
          disabled: true,
          description: 'Contact support to change your role',
        ),
        _field(
          context,
          'Promo Code',
          SpanInput(
            placeholder: 'Enter promo code',
            onChanged: (value) => setState(() => invalid = value != 'SAVE20'),
          ),
          requiredField: true,
          invalid: invalid,
          description: invalid ? null : 'Promo code accepted',
          error: 'This promo code is invalid or has expired',
        ),
        _field(
          context,
          'Gift Card Number',
          const SpanInput(
            placeholder: 'Enter 16-digit gift card number',
            keyboardType: TextInputType.number,
          ),
          description: 'Redeem your gift card at checkout',
        ),
      ]),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L13',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/fields_demo.dart#L508-L578',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var text=""
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanTextField("Email",placeholder:"you@example.com",text:$text,description:"We'll never share your email",error:text.isEmpty || text.contains("@") ? nil : "Invalid email",required:true)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L173-L174',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var text by rememberSaveable{mutableStateOf("")}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanTextField("Email",text,{text=it},placeholder="name@example.com",required=true,error=if(text.isNotEmpty()&&!text.contains('@'))"Enter a valid email" else null)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L126',
    ),
  },
  'theme-background': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => _column([
    const SpanSurface(
      background: SpanThemeBackground(),
      child: Text('Default theme: normal surface'),
    ),
    SpanSurface(
      background: SpanThemeBackground(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                SpanTokens.of(context).surfaceSecondary,
                SpanTokens.of(context).surfaceTertiary,
              ],
            ),
          ),
        ),
      ),
      child: const Text('Custom background'),
    ),
    const SpanSurface(
      background: SpanThemeBackground(glass: true),
      child: Text('Glass theme content'),
    ),
  ]);

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L244-L268',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/containers_demo.dart#L244-L268',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanThemeBackground { SpanSurface { SpanText("Adaptive background"); SpanDescription("Follows system appearance") }.padding(20) }.frame(height:160)
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L175-L176',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    var current by rememberSaveable{mutableStateOf<String?>(null)}
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            SpanThemeBackground(Modifier.fillMaxWidth().height(100.dp)){SpanText("The current theme background",Modifier.padding(16.dp))}
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L127',
    ),
  },
  'toast': {
    CatalogLanguage.flutter: CatalogSnippet(
      code: r'''import 'package:flutter/material.dart';
import 'package:span/span.dart';

Widget example(BuildContext context) => const _ToastDemo();

class _Demo extends StatelessWidget {
  const _Demo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.primary = false});
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? t.accent : t.defaultColor,
          foregroundColor: primary ? t.accentForeground : t.foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label),
      ),
    );
  }
}

class _ToastDemo extends StatelessWidget {
  const _ToastDemo();
  @override
  Widget build(BuildContext context) => _Demo(
    children: [
      for (final item in [
        (
          SpanStatus.normal,
          'Default toast',
          'Join a team',
          'Junior Garcia sent you an invitation to join Span team!',
        ),
        (
          SpanStatus.accent,
          'Accent toast',
          'You have 2 credits left',
          'Get a paid plan for more credits',
        ),
        (
          SpanStatus.success,
          'Success toast',
          'Plan upgraded',
          'You can continue using Span Chat and more',
        ),
        (
          SpanStatus.warning,
          'Warning toast',
          'No credits left',
          'Upgrade to a paid plan to continue using Span Chat',
        ),
        (
          SpanStatus.danger,
          'Danger toast',
          'Storage is full',
          'Free up space to continue',
        ),
      ])
        _Action(
          item.$2,
          () => SpanToast.show(
            context,
            label: item.$3,
            description: item.$4,
            variant: item.$1,
            actionLabel: 'Close',
          ),
        ),
      _Action(
        'Bottom toast',
        () => SpanToast.show(
          context,
          top: false,
          label: 'Saved',
          description: 'Changes have been saved',
          variant: SpanStatus.success,
        ),
      ),
    ],
  );
}''',
      source: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L11',
      details: 'https://github.com/rsmp15/span/blob/49c1c07162b5ba9a51beff1eb215a7f547bdcde4/packages/flutter/example/lib/overlays_demo.dart#L441-L501',
    ),
    CatalogLanguage.swift: CatalogSnippet(
      code: r'''import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var count=0
    @State private var toast:String?
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpanToast(message:$toast) { SpanButton("Show toast") { toast="Changes saved";count += 1 }.frame(height:160,alignment:.top) }
        }
        .padding()
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/84109813a76757ff8d9eff78f353da96efe3433d/packages/swift/Sources/SpanUI/Catalog.swift#L177-L178',
    ),
    CatalogLanguage.kotlin: CatalogSnippet(
      code: r'''import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Example() {
    SpanTheme {
        Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
            val host=remember{SnackbarHostState()};val scope=rememberCoroutineScope();SpanButton({scope.launch{host.showSnackbar("Changes saved",actionLabel="Dismiss")}}){Text("Show toast")};SpanToast(host)
        }
    }
}''',
      source: 'https://github.com/rsmp15/span/blob/05d123aacba86b45642bd6fe6e330b0f720cea2f/packages/kotlin/catalog/src/main/kotlin/dev/span/catalog/MainActivity.kt#L128',
    ),
  },
};
