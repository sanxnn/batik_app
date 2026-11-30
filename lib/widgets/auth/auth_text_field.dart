import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData? icon;
  final String? helperText;
  final Widget? prefixIcon;
  final TextStyle? labelStyle;
  final TextStyle? inputStyle;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool obscureText;
  final bool enabled;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onSubmitted;
  final int? maxLength;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.icon,
    this.helperText,
    this.prefixIcon,
    this.labelStyle,
    this.inputStyle,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.obscureText = false,
    this.enabled = true,
    this.suffixIcon,
    this.validator,
    this.onSubmitted,
    this.maxLength,
    this.maxLines = 1,
    this.autofillHints,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      style: inputStyle,
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      enabled: enabled,
      maxLength: maxLength,
      maxLines: obscureText ? 1 : maxLines,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: labelStyle == null ? label : null,
        hintText: hint,
        helperText: helperText,
        helperMaxLines: 3,
        prefixIcon: prefixIcon ?? (icon == null ? null : Icon(icon)),
        suffixIcon: suffixIcon,
        counterText: '',
        errorMaxLines: 3,
      ),
    );
    final style = labelStyle;
    if (style == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: style),
        const SizedBox(height: 8),
        Semantics(label: label, child: field),
      ],
    );
  }
}
