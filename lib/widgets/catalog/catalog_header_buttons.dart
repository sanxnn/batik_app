import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/cart_controller.dart';
import '../../views/cart_view.dart';
import '../home/home_style.dart';
import '../stitch/stitch_symbols.dart';

class CatalogBackButton extends StatelessWidget {
  const CatalogBackButton({super.key, this.overlay = false});

  final bool overlay;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Kembali',
    style: _buttonStyle(overlay),
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(StitchSymbols.arrowBack, size: 22),
  );
}

class CatalogCartButton extends StatelessWidget {
  const CatalogCartButton({super.key, this.overlay = false});

  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final count = context.select((CartController cart) => cart.totalItems);
    return Badge(
      backgroundColor: HomeStyle.orange,
      textColor: HomeStyle.ink,
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      child: IconButton(
        tooltip: count == 0 ? 'Keranjang' : 'Keranjang, $count item',
        style: _buttonStyle(overlay),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) =>
                CartView(onBrowse: () => Navigator.pop(context)),
          ),
        ),
        icon: const Icon(StitchSymbols.shoppingCart, size: 22),
      ),
    );
  }
}

ButtonStyle _buttonStyle(bool overlay) => IconButton.styleFrom(
  fixedSize: const Size.square(48),
  backgroundColor: overlay ? const Color(0xE6FFFFFF) : HomeStyle.surface,
);
