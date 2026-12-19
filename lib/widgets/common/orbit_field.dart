import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../neon/neon_card.dart';

/// Small muted label above a field ("First name", "Birthday").
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: OrbitText.body(size: 12, color: OrbitColors.muted));
}

/// The input box shell: a neon card at rest, a 1.5 px cyan border when
/// focused (as BasicInfo draws "First name").
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.child,
    required this.focused,
    this.height = 52,
    this.radius = OrbitRadii.input,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });

  final Widget child;
  final bool focused;
  final double height;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (focused) {
      return Container(
        height: height,
        padding: padding,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: OrbitColors.surface1,
          border: Border.all(color: OrbitColors.cyan, width: 1.5),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      );
    }
    return NeonCard(
      height: height,
      radius: radius,
      padding: padding,
      alignment: Alignment.centerLeft,
      child: child,
    );
  }
}

/// A text input drawn in a [FieldBox].
class OrbitTextField extends StatefulWidget {
  const OrbitTextField({
    super.key,
    required this.controller,
    this.hint,
    this.onChanged,
    this.fontSize = 15,
    this.height = 52,
    this.radius = OrbitRadii.input,
    this.prefix,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.autofillHints,
    this.textInputAction,
    this.semanticLabel,
    this.keyboardType,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final double fontSize;
  final double height;
  final double radius;

  /// Shown before the text, with a 10 px gap (the search icon).
  final Widget? prefix;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final String? semanticLabel;
  final TextInputType? keyboardType;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  State<OrbitTextField> createState() => _OrbitTextFieldState();
}

class _OrbitTextFieldState extends State<OrbitTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = OrbitText.body(size: widget.fontSize);
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      onChanged: widget.onChanged,
      style: style,
      cursorColor: OrbitColors.cyan,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      keyboardType: widget.keyboardType,
      autofocus: widget.autofocus,
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration.collapsed(
        hintText: widget.hint,
        hintStyle: style.copyWith(color: OrbitColors.muted),
      ),
    );
    return Semantics(
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: _focus.requestFocus,
        child: FieldBox(
          focused: _focus.hasFocus,
          height: widget.height,
          radius: widget.radius,
          child: widget.prefix == null
              ? field
              : Row(
                  spacing: 10,
                  children: [widget.prefix!, Expanded(child: field)],
                ),
        ),
      ),
    );
  }
}
