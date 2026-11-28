import 'package:flutter/material.dart';

import '../../models/cart_model.dart';
import '../../models/order_model.dart';
import '../catalog/catalog_image.dart';
import '../home/home_style.dart';
import 'cart_quantity_selector.dart';

class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.isUpdating,
    required this.onQuantityChanged,
    required this.onDelete,
  });

  final CartItemModel item;
  final bool isUpdating;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final variant = item.variant;
    final product = variant.product;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeStyle.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(
                    dimension: 72,
                    child: CatalogImage(
                      url: product.imageUrl,
                      label: product.name,
                      placeholderColor: const Color(0xFFEFEFF4),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: HomeStyle.text(15, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: item.exceedsStock
                              ? const Color(0xFFFEF3C7)
                              : variant.isBundle
                              ? HomeStyle.peach
                              : Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            item.exceedsStock
                                ? 'Stok: ${variant.stock}'
                                : variant.isBundle
                                ? 'Bundling'
                                : variant.name,
                            style: HomeStyle.text(
                              12,
                              weight: FontWeight.w600,
                              color: variant.isBundle
                                  ? HomeStyle.link
                                  : HomeStyle.muted,
                            ),
                          ),
                        ),
                      ),
                      if (variant.isBundle && variant.name.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            variant.name,
                            style: HomeStyle.text(13, color: HomeStyle.muted),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus ${product.name}',
                  onPressed: isUpdating ? null : onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFE5E7EB)),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  formatRupiah(item.subtotal),
                  style: HomeStyle.text(18, weight: FontWeight.w700),
                ),
                CartQuantitySelector(
                  quantity: item.quantity,
                  stock: variant.stock,
                  canRequestMoreWithoutStock: item.canRequestMoreWithoutStock,
                  isUpdating: isUpdating,
                  onChanged: onQuantityChanged,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
