import 'package:flutter/material.dart';

import '../stitch/stitch_style.dart';

class AddressAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AddressAppBar({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Size get preferredSize => const Size.fromHeight(65);

  @override
  Widget build(BuildContext context) => StitchBar(title: title, action: action);
}

class AddressFooter extends StatelessWidget {
  const AddressFooter({super.key, required this.child});

  final Widget child;

  static ButtonStyle get buttonStyle => StitchStyle.primary();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
