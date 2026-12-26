import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

enum HeroFieldVariant { primary, secondary }

enum HeroControlFieldVariant { checkbox, radio, switchControl }

class _FieldState extends InheritedWidget {
  const _FieldState({
    required this.invalid,
    required this.disabled,
    required this.requiredField,
    required this.control,
    required super.child,
  });
  final bool invalid, disabled, requiredField, control;
  static _FieldState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FieldState>();
  @override
  bool updateShouldNotify(_FieldState oldWidget) =>
      oldWidget.invalid != invalid ||
      oldWidget.disabled != disabled ||
      oldWidget.requiredField != requiredField ||
      oldWidget.control != control;
}

/// HeroUI Native TextField root: inherits validity, required and disabled
/// states by its compound children, with the native 6 dp vertical gap.
class HeroTextField extends StatelessWidget {
  const HeroTextField({
    super.key,
    required this.children,
    this.isInvalid = false,
    this.isDisabled = false,
    this.isRequired = false,
  });
  final List<Widget> children;
  final bool isInvalid, isDisabled, isRequired;
  @override
  Widget build(BuildContext context) => _FieldState(
    invalid: isInvalid,
    disabled: isDisabled,
    requiredField: isRequired,
    control: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          children[i],
        ],
      ],
    ),
  );
}

/// 16 dp medium label with inherited invalid/disabled/required state.
class HeroLabel extends StatelessWidget {
  const HeroLabel(
    this.text, {
    super.key,
    this.isInvalid,
    this.isDisabled,
    this.isRequired,
    this.onTap,
  });
  final String text;
  final bool? isInvalid, isDisabled, isRequired;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final field = _FieldState.of(context);
    final invalid = isInvalid ?? field?.invalid ?? false;
    final disabled = isDisabled ?? field?.disabled ?? false;
    final required = isRequired ?? field?.requiredField ?? false;
    return Semantics(
      enabled: !disabled,
      child: GestureDetector(
        onTap: disabled || (field?.control ?? false) ? null : onTap,
        child: Opacity(
          opacity: disabled ? HeroTokens.disabledOpacity : 1,
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: field?.control == false ? 6 : 0,
            ),
            child: Text.rich(
              TextSpan(
                text: text,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: invalid ? t.danger : t.foreground,
                ),
                children: [
                  if (required)
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: disabled ? t.muted : t.danger,
                        fontSize: 18,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HeroFieldError extends StatelessWidget {
  const HeroFieldError(this.text, {super.key, this.isInvalid});
  final String text;
  final bool? isInvalid;
  @override
  Widget build(BuildContext context) {
    final field = _FieldState.of(context);
    final invalid = isInvalid ?? field?.invalid ?? false;
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.topCenter,
      child: invalid
          ? Semantics(
              liveRegion: true,
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: field?.control == false ? 6 : 0,
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.43,
                    color: HeroTokens.of(context).danger,
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// Native Input: 48 dp minimum height, 12 dp inline padding, 14 dp radius,
/// 2 dp active/invalid outline, primary field surface or translucent secondary.
class HeroInput extends StatefulWidget {
  const HeroInput({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue = '',
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.variant = HeroFieldVariant.primary,
    this.isInvalid,
    this.isDisabled,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.prefix,
    this.suffix,
    this.maxLines = 1,
    this.minHeight = 48,
    this.semanticLabel,
  });
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String initialValue;
  final String? placeholder, semanticLabel;
  final ValueChanged<String>? onChanged, onSubmitted;
  final HeroFieldVariant variant;
  final bool? isInvalid, isDisabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final Widget? prefix, suffix;
  final int maxLines;
  final double minHeight;
  @override
  State<HeroInput> createState() => _HeroInputState();
}

class _HeroInputState extends State<HeroInput> {
  TextEditingController? _internalController;
  FocusNode? _internalFocus;
  TextEditingController get _controller =>
      widget.controller ??
      (_internalController ??= TextEditingController(
        text: widget.initialValue,
      ));
  FocusNode get _focus => widget.focusNode ?? (_internalFocus ??= FocusNode());
  @override
  void dispose() {
    _internalController?.dispose();
    _internalFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final field = _FieldState.of(context);
    final invalid = widget.isInvalid ?? field?.invalid ?? false;
    final disabled = widget.isDisabled ?? field?.disabled ?? false;
    final primary = widget.variant == HeroFieldVariant.primary;
    return AnimatedBuilder(
      animation: _focus,
      builder: (context, child) {
        final activeBorder = invalid
            ? t.danger
            : _focus.hasFocus
            ? t.accent
            : Colors.transparent;
        return Opacity(
          opacity: disabled ? HeroTokens.disabledOpacity : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: BoxConstraints(minHeight: widget.minHeight),
            decoration: BoxDecoration(
              color: primary ? t.field : t.fill,
              borderRadius: BorderRadius.circular(HeroTokens.fieldRadius),
              border: Border.all(color: activeBorder, width: 2),
              boxShadow: primary && !_focus.hasFocus && !invalid
                  ? [
                      BoxShadow(
                        color: (t.dark ? Colors.white : Colors.black)
                            .withValues(alpha: t.dark ? .14 : .04),
                        spreadRadius: .6,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: t.dark ? .4 : .04,
                        ),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
            child: Row(
              crossAxisAlignment: widget.maxLines > 1
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (widget.prefix != null) ...[
                  widget.prefix!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Semantics(
                    label: widget.semanticLabel,
                    enabled: !disabled,
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      enabled: !disabled,
                      obscureText: widget.obscureText,
                      maxLines: widget.maxLines,
                      minLines: widget.maxLines == 1 ? 1 : null,
                      keyboardType:
                          widget.keyboardType ??
                          (widget.maxLines > 1
                              ? TextInputType.multiline
                              : null),
                      textInputAction: widget.textInputAction,
                      inputFormatters: widget.inputFormatters,
                      autofillHints: widget.autofillHints,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      cursorColor: t.accent,
                      style: TextStyle(
                        color: t.foreground,
                        fontSize: 16,
                        height: 1.5,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        filled: false,
                        counterText: '',
                        hintText: widget.placeholder,
                        hintStyle: TextStyle(
                          color: t.muted,
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          vertical: widget.maxLines > 1 ? 6 : 10,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.suffix != null) ...[
                  const SizedBox(width: 12),
                  widget.suffix!,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Equivalent to InputGroup.Root + Prefix + Input + Suffix in Dart.
class HeroInputGroup extends StatelessWidget {
  const HeroInputGroup({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.initialValue = '',
    this.prefix,
    this.suffix,
    this.isDisabled,
    this.isInvalid,
    this.obscureText = false,
    this.variant = HeroFieldVariant.primary,
    this.onChanged,
    this.keyboardType,
    this.semanticLabel,
  });
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder, semanticLabel;
  final String initialValue;
  final Widget? prefix, suffix;
  final bool? isDisabled, isInvalid;
  final bool obscureText;
  final HeroFieldVariant variant;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  @override
  Widget build(BuildContext context) => HeroInput(
    controller: controller,
    focusNode: focusNode,
    initialValue: initialValue,
    placeholder: placeholder,
    prefix: prefix,
    suffix: suffix,
    isDisabled: isDisabled,
    isInvalid: isInvalid,
    obscureText: obscureText,
    variant: variant,
    onChanged: onChanged,
    keyboardType: keyboardType,
    semanticLabel: semanticLabel,
  );
}

class HeroTextArea extends StatelessWidget {
  const HeroTextArea({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue = '',
    this.placeholder,
    this.variant = HeroFieldVariant.primary,
    this.isInvalid,
    this.isDisabled,
    this.onChanged,
    this.semanticLabel,
    this.maxLines = 5,
  });
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String initialValue;
  final String? placeholder, semanticLabel;
  final bool? isInvalid, isDisabled;
  final HeroFieldVariant variant;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  @override
  Widget build(BuildContext context) => HeroInput(
    controller: controller,
    focusNode: focusNode,
    initialValue: initialValue,
    placeholder: placeholder,
    variant: variant,
    isInvalid: isInvalid,
    isDisabled: isDisabled,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    maxLines: maxLines,
    minHeight: 128,
  );
}

class HeroSearchField extends StatefulWidget {
  const HeroSearchField({
    super.key,
    this.controller,
    this.initialValue = '',
    this.placeholder = 'Search...',
    this.label,
    this.description,
    this.error,
    this.isDisabled = false,
    this.isInvalid = false,
    this.isRequired = false,
    this.showSearchIcon = true,
    this.showClearButton = true,
    this.searchIcon,
    this.onChanged,
    this.variant = HeroFieldVariant.primary,
  });
  final TextEditingController? controller;
  final String initialValue, placeholder;
  final String? label, description, error;
  final bool isDisabled, isInvalid, isRequired, showSearchIcon, showClearButton;
  final Widget? searchIcon;
  final ValueChanged<String>? onChanged;
  final HeroFieldVariant variant;
  @override
  State<HeroSearchField> createState() => _HeroSearchFieldState();
}

class _HeroSearchFieldState extends State<HeroSearchField> {
  TextEditingController? _internalController;
  TextEditingController get _controller =>
      widget.controller ??
      (_internalController ??= TextEditingController(
        text: widget.initialValue,
      ));
  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    return HeroTextField(
      isInvalid: widget.isInvalid,
      isDisabled: widget.isDisabled,
      isRequired: widget.isRequired,
      children: [
        if (widget.label != null) HeroLabel(widget.label!),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, child) => HeroInput(
            controller: _controller,
            placeholder: widget.placeholder,
            onChanged: widget.onChanged,
            variant: widget.variant,
            semanticLabel: widget.label ?? 'Search',
            prefix: widget.showSearchIcon
                ? widget.searchIcon ??
                      Icon(Icons.search, size: 20, color: t.muted)
                : null,
            suffix: widget.showClearButton && value.text.isNotEmpty
                ? SizedBox(
                    width: 36,
                    height: 42,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      tooltip: 'Clear search',
                      color: t.muted,
                      onPressed: widget.isDisabled
                          ? null
                          : () {
                              _controller.clear();
                              widget.onChanged?.call('');
                            },
                      icon: const Icon(Icons.cancel_outlined),
                    ),
                  )
                : null,
          ),
        ),
        if (widget.description != null &&
            !(widget.isInvalid && widget.error != null))
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
            child: Text(
              widget.description!,
              style: TextStyle(fontSize: 14, color: t.muted),
            ),
          ),
        if (widget.error != null) HeroFieldError(widget.error!),
      ],
    );
  }
}

class HeroInputOTP extends StatefulWidget {
  const HeroInputOTP({
    super.key,
    required this.maxLength,
    this.controller,
    this.focusNode,
    this.initialValue = '',
    this.placeholder = '',
    this.isInvalid = false,
    this.isDisabled = false,
    this.variant = HeroFieldVariant.primary,
    this.separatorAfter,
    this.pattern,
    this.pasteTransformer,
    this.onChanged,
    this.onComplete,
    this.keyboardType = TextInputType.number,
  });
  final int maxLength;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String initialValue, placeholder;
  final bool isInvalid, isDisabled;
  final HeroFieldVariant variant;
  final int? separatorAfter;
  final RegExp? pattern;
  final String Function(String)? pasteTransformer;
  final ValueChanged<String>? onChanged, onComplete;
  final TextInputType keyboardType;
  @override
  State<HeroInputOTP> createState() => _HeroInputOTPState();
}

class _HeroInputOTPState extends State<HeroInputOTP> {
  TextEditingController? _internalController;
  FocusNode? _internalFocus;
  TextEditingController get _controller =>
      widget.controller ??
      (_internalController ??= TextEditingController(
        text: widget.initialValue,
      ));
  FocusNode get _focus => widget.focusNode ?? (_internalFocus ??= FocusNode());
  @override
  void dispose() {
    _internalController?.dispose();
    _internalFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _focus]),
      builder: (context, child) {
        final value = _controller.text;
        final selection = _controller.selection.extentOffset;
        final activeIndex = (selection < 0 ? value.length : selection).clamp(
          0,
          widget.maxLength - 1,
        );
        return Opacity(
          opacity: widget.isDisabled ? HeroTokens.disabledOpacity : 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gapCount =
                  widget.maxLength -
                  1 +
                  (widget.separatorAfter != null ? 2 : 0);
              final desiredWidth = widget.maxLength * 44 + gapCount * 8;
              final available = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : desiredWidth.toDouble();
              final slotWidth = ((available - gapCount * 8) / widget.maxLength)
                  .clamp(24.0, 44.0)
                  .toDouble();
              final slots = <Widget>[];
              for (var i = 0; i < widget.maxLength; i++) {
                if (i > 0) slots.add(const SizedBox(width: 8));
                if (widget.separatorAfter == i) {
                  slots.addAll([
                    Container(
                      width: 8,
                      height: 2,
                      color: t.separator.withValues(alpha: .5),
                    ),
                    const SizedBox(width: 8),
                  ]);
                }
                final active = i == activeIndex && _focus.hasFocus;
                final char = i < value.length
                    ? value[i]
                    : (i < widget.placeholder.length
                          ? widget.placeholder[i]
                          : '');
                slots.add(
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: slotWidth,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.variant == HeroFieldVariant.primary
                          ? t.field
                          : t.fill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: widget.isInvalid
                            ? t.danger
                            : active
                            ? t.accent
                            : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: widget.variant == HeroFieldVariant.primary
                          ? [
                              BoxShadow(
                                color: (t.dark ? Colors.white : Colors.black)
                                    .withValues(alpha: t.dark ? .14 : .04),
                                spreadRadius: .5,
                              ),
                            ]
                          : null,
                    ),
                    child: char.isNotEmpty
                        ? Text(
                            char,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: i < value.length
                                  ? t.foreground
                                  : t.muted.withValues(alpha: .5),
                            ),
                          )
                        : active
                        ? Container(width: 2, height: 22, color: t.muted)
                        : null,
                  ),
                );
              }
              return Stack(
                children: [
                  ExcludeSemantics(
                    child: Row(mainAxisSize: MainAxisSize.min, children: slots),
                  ),
                  Positioned.fill(
                    child: Semantics(
                      label: 'Verification code',
                      child: Opacity(
                        opacity: .01,
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          enabled: !widget.isDisabled,
                          keyboardType: widget.keyboardType,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          maxLength: widget.maxLength,
                          showCursor: false,
                          inputFormatters: [
                            if (widget.pasteTransformer != null)
                              TextInputFormatter.withFunction((
                                oldValue,
                                newValue,
                              ) {
                                final transformed = widget.pasteTransformer!(
                                  newValue.text,
                                );
                                return TextEditingValue(
                                  text: transformed,
                                  selection: TextSelection.collapsed(
                                    offset: transformed.length,
                                  ),
                                );
                              }),
                            FilteringTextInputFormatter.allow(
                              widget.pattern ?? RegExp(r'[0-9]'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            counterText: '',
                            border: InputBorder.none,
                          ),
                          onChanged: (value) {
                            widget.onChanged?.call(value);
                            if (value.length == widget.maxLength) {
                              widget.onComplete?.call(value);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class HeroControlField extends StatelessWidget {
  const HeroControlField({
    super.key,
    required this.children,
    required this.isSelected,
    this.onSelectedChange,
    this.isInvalid = false,
    this.isRequired = false,
    this.isDisabled = false,
    this.variant = HeroControlFieldVariant.checkbox,
    this.indicatorFirst = false,
    this.indicator,
  });
  final List<Widget> children;
  final bool isSelected, isInvalid, isRequired, isDisabled, indicatorFirst;
  final ValueChanged<bool>? onSelectedChange;
  final HeroControlFieldVariant variant;
  final Widget? indicator;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final enabled = !isDisabled && onSelectedChange != null;
    final color = isInvalid ? t.danger : t.accent;
    final decoration = BoxDecoration(
      color: isSelected ? color : t.defaultColor,
      borderRadius: BorderRadius.circular(
        variant == HeroControlFieldVariant.radio ? 12 : 7,
      ),
    );
    final mark =
        indicator ??
        (variant == HeroControlFieldVariant.switchControl
            ? AnimatedContainer(
                duration: const Duration(milliseconds: 130),
                width: 44,
                height: 26,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isSelected ? color : t.defaultColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Align(
                  alignment: isSelected
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              )
            : Container(
                width: 24,
                height: 24,
                decoration: decoration,
                alignment: Alignment.center,
                child: isSelected
                    ? (variant == HeroControlFieldVariant.radio
                          ? Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            )
                          : const Icon(
                              Icons.check,
                              size: 17,
                              color: Colors.white,
                            ))
                    : null,
              ));
    return _FieldState(
      invalid: isInvalid,
      disabled: isDisabled,
      requiredField: isRequired,
      control: true,
      child: Semantics(
        checked: isSelected,
        enabled: enabled,
        onTap: enabled ? () => onSelectedChange!(!isSelected) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onSelectedChange!(!isSelected) : null,
          child: Row(
            children: [
              if (indicatorFirst) ...[
                Opacity(opacity: isDisabled ? .5 : 1, child: mark),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: children,
                ),
              ),
              if (!indicatorFirst) ...[
                const SizedBox(width: 12),
                Opacity(opacity: isDisabled ? .5 : 1, child: mark),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
