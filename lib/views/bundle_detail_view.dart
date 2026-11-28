import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/bundle_controller.dart';
import '../controllers/cart_controller.dart';
import '../core/utils/api_error.dart';
import '../models/bundle_model.dart';
import '../models/order_model.dart';
import '../widgets/common/content_state.dart';
import '../widgets/catalog/catalog_add_button.dart';
import '../widgets/catalog/catalog_image.dart';
import '../widgets/catalog/catalog_header_buttons.dart';
import '../widgets/home/home_style.dart';

class BundleDetailView extends StatefulWidget {
  final int bundleId;

  const BundleDetailView({super.key, required this.bundleId});

  @override
  State<BundleDetailView> createState() => _BundleDetailViewState();
}

class _BundleDetailViewState extends State<BundleDetailView> {
  late Future<BundleModel> _detail;
  int? _variantId;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _detail = _getDetail();
  }

  Future<BundleModel> _getDetail() =>
      context.read<BundleController>().service.getBundle(widget.bundleId);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      shape: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      title: Row(
        spacing: 8,
        children: [
          const CatalogBackButton(),
          Expanded(
            child: Text(
              'Detail Paket Bundling',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: HomeStyle.text(18, weight: FontWeight.w700),
            ),
          ),
          const CatalogCartButton(),
        ],
      ),
    ),
    body: FutureBuilder(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ContentLoading(label: 'Memuat detail paket');
        }
        if (snapshot.hasError) {
          return ContentState(
            icon: Icons.sync_problem_rounded,
            message: apiErrorMessage(snapshot.error!),
            onRetry: () => setState(() => _detail = _getDetail()),
          );
        }
        final bundle = snapshot.data!;
        final variant =
            bundle.variants
                .where((variant) => variant.id == _variantId)
                .firstOrNull ??
            bundle.variants.where((option) => option.stock > 0).firstOrNull ??
            bundle.variants.firstOrNull;
        final cart = context.watch<CartController>();
        final busy = cart.isUpdating;
        final inCart = cart.items
            .where((item) => item.variant.id == variant?.id)
            .fold(0, (count, item) => count + item.quantity);
        final remaining = math.max(0, (variant?.stock ?? 0) - inCart);
        final quantity = remaining > 0 ? _quantity.clamp(1, remaining) : 1;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CatalogImage(
                            url: bundle.imageUrl,
                            label: bundle.name,
                            placeholderColor: HomeStyle.surface,
                          ),
                          if (variant != null && variant.components.isNotEmpty)
                            Positioned(
                              top: 8,
                              left: 8,
                              right: 8,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: _badge(
                                  'Paket Bundling • ${variant.components.length} Komponen',
                                  HomeStyle.peach,
                                  ink: HomeStyle.link,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    bundle.name,
                    style: HomeStyle.text(24, weight: FontWeight.w700),
                  ),
                  if (variant != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      formatRupiah(variant.price),
                      style: HomeStyle.text(24, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _badge(
                        variant.stock > 0
                            ? 'Stok paket: ${variant.stock}'
                            : 'Stok paket habis',
                        variant.stock > 0
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                      ),
                    ),
                  ],
                  if (bundle.description case final description?
                      when description.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      description,
                      style: HomeStyle.text(14, color: HomeStyle.muted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(color: Color(0xFFE5E7EB)),
                  Text(
                    'Isi Paket & Pilih Varian',
                    style: HomeStyle.text(18, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (bundle.variants.isEmpty)
                    Text(
                      'Varian paket belum tersedia.',
                      style: HomeStyle.text(14, color: HomeStyle.muted),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in bundle.variants)
                          Semantics(
                            selected: option.id == variant?.id,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: option.id == variant?.id
                                    ? HomeStyle.peach
                                    : Colors.white,
                                foregroundColor: option.id == variant?.id
                                    ? HomeStyle.link
                                    : HomeStyle.ink,
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: BorderSide(
                                  color: option.id == variant?.id
                                      ? HomeStyle.orange
                                      : const Color(0xFFE5E7EB),
                                  width: option.id == variant?.id ? 2 : 1,
                                ),
                                textStyle: HomeStyle.text(
                                  13,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      _variantId = option.id;
                                      _quantity = 1;
                                    }),
                              child: Text(option.name),
                            ),
                          ),
                      ],
                    ),
                  if (variant != null)
                    for (final component in variant.components)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: HomeStyle.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                Text(
                                  component.productName,
                                  style: HomeStyle.text(
                                    15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${component.quantity} × ${component.name}',
                                  style: HomeStyle.text(
                                    13,
                                    color: HomeStyle.muted,
                                  ),
                                ),
                                _badge(
                                  'Stok: ${component.stock}',
                                  component.stock >= component.quantity
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFEE2E2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            if (variant != null)
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: SafeArea(
                  minimum: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  top: false,
                  child: Row(
                    spacing: 8,
                    children: [
                      DecoratedBox(
                        decoration: const ShapeDecoration(
                          color: HomeStyle.surface,
                          shape: StadiumBorder(),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Kurangi jumlah paket',
                              onPressed: busy || quantity <= 1
                                  ? null
                                  : () => setState(
                                      () => _quantity = quantity - 1,
                                    ),
                              icon: const Icon(Icons.remove, size: 20),
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 24),
                              child: Text(
                                '$quantity',
                                textAlign: TextAlign.center,
                                style: HomeStyle.text(
                                  15,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tambah jumlah paket',
                              onPressed: busy || quantity >= remaining
                                  ? null
                                  : () => setState(
                                      () => _quantity = quantity + 1,
                                    ),
                              icon: const Icon(Icons.add, size: 20),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: CatalogAddButton(
                          variantId: remaining > 0 ? variant.id : null,
                          quantity: quantity,
                          label: remaining > 0
                              ? 'Tambah Paket ke Keranjang'
                              : variant.stock > 0
                              ? 'Batas stok tercapai'
                              : 'Stok paket habis',
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            shape: const StadiumBorder(),
                            backgroundColor: HomeStyle.orange,
                            foregroundColor: HomeStyle.ink,
                            textStyle: HomeStyle.text(
                              13,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _badge(String text, Color color, {Color ink = HomeStyle.ink}) =>
      DecoratedBox(
        decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            text,
            style: HomeStyle.text(12, weight: FontWeight.w600, color: ink),
          ),
        ),
      );
}
