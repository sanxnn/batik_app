import 'package:flutter/material.dart';

import '../catalog/catalog_header_buttons.dart';
import '../home/home_style.dart';

class AddressAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AddressAppBar({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: Colors.white,
    toolbarHeight: preferredSize.height,
    titleSpacing: 16,
    automaticallyImplyLeading: false,
    shape: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
    title: Row(
      spacing: 8,
      children: [
        const CatalogBackButton(),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: HomeStyle.text(18, weight: FontWeight.w700),
          ),
        ),
        ?action,
      ],
    ),
  );
}

class AddressFooter extends StatelessWidget {
  const AddressFooter({super.key, required this.child});

  final Widget child;

  static ButtonStyle get buttonStyle => FilledButton.styleFrom(
    backgroundColor: HomeStyle.orange,
    foregroundColor: HomeStyle.ink,
    minimumSize: const Size(0, 52),
    shape: const StadiumBorder(),
    textStyle: HomeStyle.text(15, weight: FontWeight.w600),
  );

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
