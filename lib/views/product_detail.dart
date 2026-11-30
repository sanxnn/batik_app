import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/cart_controller.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../widgets/catalog/catalog_add_button.dart';
import '../widgets/catalog/catalog_image.dart';
import '../widgets/catalog/catalog_header_buttons.dart';
import '../widgets/home/home_style.dart';
import 'custom_order_view.dart';

class ProductDetailView extends StatefulWidget {
  const ProductDetailView({super.key, required this.product});

  final ProductModel product;

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  late ProductModel _product;
  VariantModel? _variant;
  int _quantity = 1;
  int _refreshGeneration = 0;
  String? _refreshError;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _variant = _defaultVariant(_product);
    _refreshProduct();
  }

  VariantModel? _defaultVariant(ProductModel product) =>
      product.variants.where((variant) => variant.stock > 0).firstOrNull ??
      product.variants.where(product.canPurchase).firstOrNull ??
      product.variants.firstOrNull;

  Future<void> _refreshProduct() async {
    final generation = ++_refreshGeneration;
    final result = await ProductService().getProduct(widget.product.id);
    final updated = result.data;
    if (!mounted || generation != _refreshGeneration) return;
    if (updated == null) {
      setState(() => _refreshError = result.message);
      return;
    }
    setState(() {
      _refreshError = null;
      _product = updated;
      _variant =
          updated.variants
              .where((variant) => variant.id == _variant?.id)
              .firstOrNull ??
          _defaultVariant(updated);
      final stock = _variant?.stock ?? 0;
      if (stock > 0 && _quantity > stock) _quantity = stock;
    });
  }

  @override
  Widget build(BuildContext context) {
    final variant = _variant;
    final busy = context.select((CartController cart) => cart.isUpdating);
    final canPurchase = variant != null && _product.canPurchase(variant);
    final preOrder = variant != null && _product.isPreOrder(variant);
    final (availability, statusColor) = switch (variant) {
      null => ('Varian belum tersedia', HomeStyle.surface),
      _ when preOrder => ('Pre-Order', const Color(0xFFFEF3C7)),
      _ when variant.stock > 0 => (
        'Stok Tersedia (${variant.stock})',
        const Color(0xFFDCFCE7),
      ),
      _ => ('Stok Habis', const Color(0xFFFEE2E2)),
    };

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refreshProduct,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CatalogImage(
                      url: _product.imageUrl,
                      label: _product.name,
                      placeholderColor: HomeStyle.surface,
                    ),
                    const Positioned(
                      left: 16,
                      right: 16,
                      top: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          CatalogBackButton(overlay: true),
                          CatalogCartButton(overlay: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _badge(availability, statusColor),
                        if (_product.category case final category?)
                          _badge(
                            category.name,
                            HomeStyle.surface,
                            ink: HomeStyle.muted,
                          ),
                      ],
                    ),
                    if (variant != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        formatRupiah(variant.price),
                        style: HomeStyle.text(
                          24,
                          weight: FontWeight.w700,
                        ).copyWith(letterSpacing: -0.48, height: 1.2),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: Text(
                        _product.name,
                        style: HomeStyle.text(
                          18,
                          weight: FontWeight.w700,
                        ).copyWith(height: 1.25),
                      ),
                    ),
                    if (_refreshError case final message?) ...[
                      const SizedBox(height: 12),
                      Text(
                        message,
                        style: HomeStyle.text(13, color: HomeStyle.muted),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _refreshProduct,
                          child: const Text('Coba muat ulang'),
                        ),
                      ),
                    ],
                    if (_product.variants.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFFE5E7EB), height: 16),
                      Text(
                        'Pilih Varian',
                        style: HomeStyle.text(13, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in _product.variants)
                            _variantButton(
                              option,
                              selected: option.id == variant?.id,
                              busy: busy,
                            ),
                        ],
                      ),
                    ],
                    if (canPurchase) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Text(
                            'Jumlah',
                            style: HomeStyle.text(13, weight: FontWeight.w600),
                          ),
                          DecoratedBox(
                            decoration: const ShapeDecoration(
                              color: HomeStyle.surface,
                              shape: StadiumBorder(),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Kurangi jumlah',
                                  onPressed: busy || _quantity <= 1
                                      ? null
                                      : () => setState(() => _quantity--),
                                  icon: const Icon(Icons.remove, size: 20),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                  ),
                                  child: Text(
                                    '$_quantity',
                                    textAlign: TextAlign.center,
                                    style: HomeStyle.text(
                                      15,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Tambah jumlah',
                                  onPressed:
                                      busy ||
                                          (!preOrder &&
                                              _quantity >= variant.stock)
                                      ? null
                                      : () => setState(() => _quantity++),
                                  icon: const Icon(Icons.add, size: 20),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_product.description case final description?
                        when description.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFFE5E7EB), height: 16),
                      Semantics(
                        header: true,
                        child: Text(
                          'Deskripsi Produk',
                          style: HomeStyle.text(18, weight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: HomeStyle.text(
                          14,
                          color: HomeStyle.muted,
                        ).copyWith(height: 1.45),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Row(
            spacing: 16,
            children: [
              IconButton.outlined(
                tooltip: 'Info pesanan custom',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const CustomOrderView(),
                  ),
                ),
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(52),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                  foregroundColor: HomeStyle.ink,
                ),
                icon: const Icon(Icons.design_services_outlined, size: 22),
              ),
              Expanded(
                child: CatalogAddButton(
                  variantId: canPurchase ? variant.id : null,
                  quantity: _quantity,
                  label: preOrder
                      ? 'Pre-Order'
                      : canPurchase
                      ? 'Tambah ke Keranjang'
                      : 'Tidak Tersedia',
                  addIcon: const Icon(Icons.shopping_bag_outlined, size: 20),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: const StadiumBorder(),
                    backgroundColor: HomeStyle.orange,
                    foregroundColor: HomeStyle.charcoal,
                    textStyle: HomeStyle.text(15, weight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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

  Widget _variantButton(
    VariantModel option, {
    required bool selected,
    required bool busy,
  }) {
    final unavailable = !_product.canPurchase(option);
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: busy || unavailable
            ? null
            : () => setState(() {
                _variant = option;
                _quantity = 1;
              }),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: selected ? HomeStyle.peach : HomeStyle.surface,
          disabledBackgroundColor: const Color(0xFFEFEFF4),
          foregroundColor: selected ? HomeStyle.link : HomeStyle.ink,
          disabledForegroundColor: HomeStyle.muted,
          side: selected && !unavailable
              ? const BorderSide(color: HomeStyle.orange, width: 2)
              : BorderSide.none,
          textStyle: HomeStyle.text(13, weight: FontWeight.w600).copyWith(
            decoration: unavailable ? TextDecoration.lineThrough : null,
          ),
        ),
        child: Text(option.name),
      ),
    );
  }
}
