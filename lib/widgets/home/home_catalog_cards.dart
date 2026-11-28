import 'package:flutter/material.dart';

import '../../models/bundle_model.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../views/bundle_detail_view.dart';
import '../../views/product_detail.dart';
import '../catalog/catalog_add_button.dart';
import '../catalog/catalog_image.dart';
import 'home_style.dart';

class HomeProductCard extends StatelessWidget {
  const HomeProductCard({
    super.key,
    required this.product,
    this.catalog = false,
  });

  final ProductModel product;
  final bool catalog;

  @override
  Widget build(BuildContext context) {
    final inStock = product.variants.any((variant) => variant.stock > 0);
    final preOrder = product.variants.any(product.isPreOrder);
    final (label, color) = inStock
        ? ('Stok Tersedia', const Color(0xFFDCFCE7))
        : preOrder
        ? ('Pre-Order', const Color(0xFFFEF3C7))
        : ('Stok Habis', HomeStyle.surface);
    final unavailable = !inStock && !preOrder;
    return CatalogGridCard(
      name: product.name,
      image: product.imageUrl,
      badge: label,
      badgeColor: unavailable && catalog ? const Color(0xFFFEE2E2) : color,
      price: product.variants.isEmpty ? null : product.formattedPrice,
      muted: catalog && unavailable,
      alignPrices: catalog,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailView(product: product),
        ),
      ),
    );
  }
}

class CatalogGridCard extends StatelessWidget {
  const CatalogGridCard({
    super.key,
    required this.name,
    required this.image,
    required this.badge,
    required this.badgeColor,
    required this.price,
    required this.onTap,
    this.muted = false,
    this.alignPrices = true,
  });

  final String name;
  final String image;
  final String badge;
  final Color badgeColor;
  final String? price;
  final VoidCallback onTap;
  final bool muted;
  final bool alignPrices;

  @override
  Widget build(BuildContext context) {
    final ink = muted ? HomeStyle.muted : HomeStyle.ink;
    final title = HomeStyle.text(15, weight: FontWeight.w600, color: ink);
    final priceText = price;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CatalogImage(
                    url: image,
                    label: name,
                    placeholderColor: HomeStyle.surface,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  badge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HomeStyle.text(12, weight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: alignPrices
                    ? MediaQuery.textScalerOf(context).scale(15) *
                          2 *
                          title.height!
                    : 0,
              ),
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: title,
              ),
            ),
            const SizedBox(height: 4),
            if (priceText != null)
              Text(
                priceText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: HomeStyle.text(18, weight: FontWeight.w700, color: ink),
              ),
          ],
        ),
      ),
    );
  }
}

class HomeBundleCard extends StatelessWidget {
  const HomeBundleCard({super.key, required this.bundle});

  final BundleModel bundle;

  @override
  Widget build(BuildContext context) {
    final variants = [...bundle.variants]
      ..sort((a, b) => a.price.compareTo(b.price));
    final variant = variants.firstOrNull;
    final available = variants.where((item) => item.stock > 0).firstOrNull;
    void open() => Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BundleDetailView(bundleId: bundle.id),
      ),
    );
    return Card(
      color: HomeStyle.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: open,
              borderRadius: BorderRadius.circular(12),
              child: Row(
                spacing: 16,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox.square(
                      dimension: 88,
                      child: CatalogImage(
                        url: bundle.imageUrl,
                        label: bundle.name,
                        placeholderColor: const Color(0xFFEFEFF4),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bundle.name,
                          style: HomeStyle.text(18, weight: FontWeight.w700),
                        ),
                        if (bundle.description case final description?
                            when description.isNotEmpty)
                          Text(
                            description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: HomeStyle.text(13, color: HomeStyle.muted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (variant != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        variants.length == 1 ? 'Harga Paket' : 'Harga Mulai',
                        style: HomeStyle.text(12, color: HomeStyle.muted),
                      ),
                      Text(
                        formatRupiah(variant.price),
                        style: HomeStyle.text(18, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                if (variants.length == 1 && available != null)
                  FilledButtonTheme(
                    data: FilledButtonThemeData(
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeStyle.orange,
                        foregroundColor: HomeStyle.ink,
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                    child: CatalogAddButton(
                      variantId: available.id,
                      label: 'Keranjang',
                    ),
                  )
                else
                  TextButton(onPressed: open, child: const Text('Lihat Paket')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
