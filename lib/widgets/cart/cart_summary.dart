import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../home/home_style.dart';

class CartSummary extends StatelessWidget {
  const CartSummary({
    super.key,
    required this.totalPrice,
    required this.onCheckout,
  });

  final double totalPrice;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Subtotal',
                style: HomeStyle.text(13, color: HomeStyle.muted),
              ),
              Text(
                formatRupiah(totalPrice),
                style: HomeStyle.text(18, weight: FontWeight.w700),
              ),
            ],
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: HomeStyle.orange,
              foregroundColor: HomeStyle.ink,
              minimumSize: const Size(0, 52),
              shape: const StadiumBorder(),
              textStyle: HomeStyle.text(15, weight: FontWeight.w600),
            ),
            onPressed: onCheckout,
            child: const Text('Lanjut Checkout'),
          ),
        ],
      ),
    ),
  );
}
