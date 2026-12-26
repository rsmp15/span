import 'package:flutter/material.dart';
import 'package:heroui_flutter/src/fields.dart';
import 'package:heroui_flutter/src/tokens.dart';

Map<String, WidgetBuilder> fieldsDemos() => {
  'input': (_) => const _InputDemo(),
  'input-group': (_) => const _GroupDemo(),
  'input-otp': (_) => const _OtpDemo(),
  'label': (_) => const _LabelDemo(),
  'control-field': (_) => const _ControlDemo(),
  'field-error': (_) => const _ErrorDemo(),
  'search-field': (_) => const _SearchDemo(),
  'text-area': (_) => const _AreaDemo(),
  'text-field': (_) => const _TextFieldDemo(),
};

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: HeroTokens.of(context).foreground,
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
    style: TextStyle(color: HeroTokens.of(context).muted, fontSize: 14),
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
}) => HeroTextField(
  isRequired: requiredField,
  isDisabled: disabled,
  isInvalid: invalid,
  children: [
    HeroLabel(label),
    input,
    if (description != null) _description(context, description),
    if (error != null) HeroFieldError(error),
  ],
);

class _InputDemo extends StatelessWidget {
  const _InputDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Basic', [
        const HeroInput(
          placeholder: 'Enter your email',
          keyboardType: TextInputType.emailAddress,
        ),
      ]),
      _section(context, 'With label and description', [
        _field(
          context,
          'Email',
          const HeroInput(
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
          const HeroInput(placeholder: 'Primary style input'),
          description: 'Default variant with primary styling',
        ),
        _field(
          context,
          'Secondary Variant',
          const HeroInput(
            placeholder: 'Secondary style input',
            variant: HeroFieldVariant.secondary,
          ),
          description: 'Secondary variant for surfaces',
        ),
      ]),
      _section(context, 'States', [
        _field(
          context,
          'Email',
          const HeroInput(placeholder: 'Enter your email'),
          requiredField: true,
        ),
        _field(
          context,
          'Disabled',
          const HeroInput(
            initialValue: 'Read only value',
            placeholder: 'Cannot edit',
          ),
          disabled: true,
        ),
        _field(
          context,
          'Invalid',
          const HeroInput(
            initialValue: 'invalid-email',
            placeholder: 'Enter your email',
          ),
          invalid: true,
          error: 'Please enter a valid email address',
        ),
      ]),
    ],
  );
}

class _GroupDemo extends StatefulWidget {
  const _GroupDemo();
  @override
  State<_GroupDemo> createState() => _GroupDemoState();
}

class _GroupDemoState extends State<_GroupDemo> {
  bool obscure = true;
  @override
  Widget build(BuildContext context) {
    final muted = HeroTokens.of(context).muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(context, 'Password', [
          HeroInputGroup(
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
          HeroInputGroup(
            placeholder: 'Username',
            prefix: Text('@', style: TextStyle(color: muted, fontSize: 16)),
          ),
          HeroInputGroup(
            placeholder: '4242 4242 4242 4242',
            keyboardType: TextInputType.number,
            prefix: Icon(Icons.credit_card, color: muted, size: 20),
          ),
          HeroInputGroup(
            placeholder: 'Search products...',
            suffix: Icon(Icons.search, color: muted, size: 20),
          ),
          HeroInputGroup(
            placeholder: 'heroui.com',
            suffix: Text('.com', style: TextStyle(color: muted)),
          ),
        ]),
        _section(context, 'Phone number', [
          _field(
            context,
            'Phone number',
            HeroInputGroup(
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
}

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
        const HeroLabel('Verify account'),
        _description(context, 'Enter the 6-digit verification code'),
        HeroInputOTP(
          maxLength: 6,
          separatorAfter: 3,
          onComplete: (v) => setState(() => completed = v),
        ),
        if (completed.isNotEmpty)
          _description(context, 'Completed: $completed'),
      ]),
      _section(context, 'Enter your PIN', [const HeroInputOTP(maxLength: 4)]),
      _section(context, 'Placeholder and disabled', [
        const HeroInputOTP(
          maxLength: 6,
          placeholder: '------',
          separatorAfter: 3,
          variant: HeroFieldVariant.secondary,
        ),
        const HeroLabel('Disabled', isDisabled: true),
        const HeroInputOTP(maxLength: 6, isDisabled: true, separatorAfter: 3),
      ]),
      _section(context, 'Invalid', [
        const HeroLabel('Enter verification code', isInvalid: true),
        const HeroInputOTP(maxLength: 6, separatorAfter: 3, isInvalid: true),
        const HeroFieldError('Invalid verification code', isInvalid: true),
      ]),
      _section(context, 'Letters only', [
        HeroInputOTP(
          maxLength: 6,
          separatorAfter: 3,
          keyboardType: TextInputType.text,
          pattern: RegExp(r'[a-zA-Z]'),
        ),
      ]),
    ],
  );
}

class _LabelDemo extends StatelessWidget {
  const _LabelDemo();
  @override
  Widget build(BuildContext context) => _section(context, 'Label states', [
    _field(
      context,
      'Username',
      const HeroInput(placeholder: 'Choose a username'),
    ),
    _field(
      context,
      'Password',
      const HeroInput(placeholder: 'Create a password', obscureText: true),
      requiredField: true,
    ),
    _field(
      context,
      'Confirm password',
      const HeroInput(placeholder: 'Confirm your password', obscureText: true),
      invalid: true,
      error: 'Passwords do not match',
    ),
    _field(
      context,
      'Subscription plan',
      const HeroInput(initialValue: 'Premium'),
      disabled: true,
    ),
  ]);
}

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
        HeroControlField(
          isSelected: notifications,
          variant: HeroControlFieldVariant.switchControl,
          onSelectedChange: (v) => setState(() => notifications = v),
          children: [
            const HeroLabel('Two-factor authentication'),
            _description(
              context,
              'Add an extra layer of security to your account.',
            ),
          ],
        ),
        HeroControlField(
          isSelected: biometric,
          variant: HeroControlFieldVariant.switchControl,
          onSelectedChange: (v) => setState(() => biometric = v),
          children: [
            const HeroLabel('Biometric authentication'),
            _description(context, 'Use Face ID or fingerprint to sign in.'),
          ],
        ),
      ]),
      _section(context, 'Checkbox and radio variants', [
        HeroControlField(
          isSelected: terms,
          indicatorFirst: true,
          isRequired: true,
          isInvalid: !terms,
          onSelectedChange: (v) => setState(() => terms = v),
          children: [
            const HeroLabel('Accept terms'),
            const HeroFieldError('You must accept the terms'),
          ],
        ),
        for (var i = 0; i < 2; i++)
          HeroControlField(
            isSelected: radio == i,
            indicatorFirst: true,
            variant: HeroControlFieldVariant.radio,
            onSelectedChange: (_) => setState(() => radio = i),
            children: [HeroLabel('Option ${i + 1}')],
          ),
        const HeroControlField(
          isSelected: true,
          isDisabled: true,
          variant: HeroControlFieldVariant.switchControl,
          children: [HeroLabel('Disabled selection')],
        ),
      ]),
    ],
  );
}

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
        HeroTextField(
          isInvalid: invalid,
          isRequired: true,
          children: [
            const HeroLabel('Username', isInvalid: false),
            HeroInput(
              placeholder: 'Enter username',
              initialValue: 'taken',
              onChanged: (v) => setState(() => invalid = v == 'taken'),
            ),
            const HeroFieldError('Username is already taken'),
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
          const HeroInput(
            obscureText: true,
            placeholder: 'Enter your password',
          ),
          invalid: true,
          error: 'Must contain at least 8 characters',
        ),
        _field(
          context,
          'Email Address',
          const HeroInput(initialValue: 'user@example'),
          invalid: true,
          error: 'Please enter a valid email address',
        ),
        _field(
          context,
          'Phone Number',
          const HeroInput(initialValue: '+1 (555) 000-0000'),
          invalid: true,
          error: 'Invalid phone number',
        ),
      ]),
    ],
  );
}

class _SearchDemo extends StatelessWidget {
  const _SearchDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Basic', [
        const HeroSearchField(),
        const HeroSearchField(showSearchIcon: false),
        const HeroSearchField(
          label: 'Find products',
          description: 'Search by name, category, or SKU',
        ),
      ]),
      _section(context, 'States and custom icons', [
        const HeroSearchField(
          label: 'Active search',
          description: 'Type to search',
        ),
        const HeroSearchField(
          label: 'Search users',
          isInvalid: true,
          error: 'Enter a valid search term',
          initialValue: '?',
        ),
        const HeroSearchField(
          label: 'Search',
          searchIcon: Text('🔎'),
          description: 'Uses a custom search emoji icon',
        ),
        const HeroSearchField(
          label: 'Disabled search',
          initialValue: 'Previous query',
          isDisabled: true,
          description: 'Search is temporarily unavailable',
        ),
      ]),
    ],
  );
}

class _AreaDemo extends StatelessWidget {
  const _AreaDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(context, 'Basic', [
        const HeroTextArea(placeholder: 'Enter your message'),
        _field(
          context,
          'Message',
          const HeroTextArea(placeholder: 'Enter your message here...'),
          description: 'Tell us what you think.',
        ),
      ]),
      _section(context, 'Variants', [
        _field(
          context,
          'Primary Variant',
          const HeroTextArea(placeholder: 'Primary style text area'),
        ),
        _field(
          context,
          'Secondary Variant',
          const HeroTextArea(
            placeholder: 'Secondary style text area',
            variant: HeroFieldVariant.secondary,
          ),
        ),
      ]),
      _section(context, 'States', [
        _field(
          context,
          'Disabled',
          const HeroTextArea(
            initialValue: 'Read only message',
            placeholder: 'Cannot edit',
          ),
          disabled: true,
        ),
        _field(
          context,
          'Invalid',
          const HeroTextArea(placeholder: 'Enter your message'),
          invalid: true,
          error: 'Message is required',
        ),
      ]),
    ],
  );
}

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
          const HeroInput(
            placeholder: 'Enter your email',
            keyboardType: TextInputType.emailAddress,
          ),
          requiredField: true,
          description: 'Enter your email address.',
        ),
        _field(
          context,
          'Password',
          const HeroInput(
            placeholder: 'Enter your password',
            obscureText: true,
          ),
          requiredField: true,
        ),
        _field(
          context,
          'Account ID',
          const HeroInput(initialValue: 'ACC-2024-12345'),
          description: 'Your unique account identifier',
        ),
        _field(
          context,
          'User Role',
          const HeroInput(initialValue: 'Administrator'),
          disabled: true,
          description: 'Contact support to change your role',
        ),
        _field(
          context,
          'Promo Code',
          HeroInput(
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
          const HeroInput(
            placeholder: 'Enter 16-digit gift card number',
            keyboardType: TextInputType.number,
          ),
          description: 'Redeem your gift card at checkout',
        ),
      ]),
    ],
  );
}
