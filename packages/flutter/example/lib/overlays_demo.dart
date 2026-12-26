import 'package:flutter/material.dart';
import 'package:spankit/spankit.dart';

Map<String, WidgetBuilder> overlaysDemos() => {
  'alert': (_) => const _AlertDemo(),
  'bottom-sheet': (_) => const _SheetDemo(),
  'dialog': (_) => const _DialogDemo(),
  'menu': (_) => const _MenuDemo(),
  'sub-menu': (_) => const _SubMenuDemo(),
  'popover': (_) => const _PopoverDemo(),
  'toast': (_) => const _ToastDemo(),
  'portal': (_) => const _PortalDemo(),
};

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

void _ignore(String _) {}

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
          'Junior Garcia sent you an invitation to join SpanKit team!',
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
          'You can continue using SpanKit Chat and more',
        ),
        (
          SpanStatus.warning,
          'Warning toast',
          'No credits left',
          'Upgrade to a paid plan to continue using SpanKit Chat',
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
}
