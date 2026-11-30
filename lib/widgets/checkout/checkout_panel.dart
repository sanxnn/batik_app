import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../home/home_style.dart';

class CheckoutPanel extends StatelessWidget {
  const CheckoutPanel({super.key, required this.child, this.highlight = false});

  final Widget child;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: highlight ? HomeStyle.peach : HomeStyle.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

class CheckoutAmount extends StatelessWidget {
  const CheckoutAmount(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
  });

  final String label;
  final num value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 4,
    alignment: WrapAlignment.spaceBetween,
    children: [
      Text(label, style: HomeStyle.text(13, color: HomeStyle.muted)),
      Text(
        formatRupiah(value),
        style: HomeStyle.text(
          strong ? 18 : 14,
          weight: strong ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    ],
  );
}
