import 'package:flutter/material.dart';

import '../stitch/stitch_style.dart';
import '../stitch/stitch_symbols.dart';

class CartQuantitySelector extends StatelessWidget {
  const CartQuantitySelector({
    super.key,
    required this.quantity,
    required this.stock,
    required this.canRequestMoreWithoutStock,
    required this.isUpdating,
    required this.onChanged,
  });

  final int quantity;
  final int stock;
  final bool canRequestMoreWithoutStock;
  final bool isUpdating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Kurangi jumlah',
            onPressed: quantity > 1 && !isUpdating
                ? () => onChanged(quantity - 1)
                : null,
            icon: const Icon(StitchSymbols.remove, size: 18),
          ),
          Semantics(
            label: 'Jumlah $quantity',
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 24),
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: StitchStyle.label,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tambah jumlah',
            onPressed:
                !isUpdating && (canRequestMoreWithoutStock || quantity < stock)
                ? () => onChanged(quantity + 1)
                : null,
            icon: const Icon(StitchSymbols.add, size: 18),
          ),
        ],
      ),
    );
  }
}
