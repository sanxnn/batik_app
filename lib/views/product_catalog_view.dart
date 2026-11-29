import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/bundle_controller.dart';
import '../controllers/product_controller.dart';
import '../models/bundle_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../widgets/catalog/catalog_header_buttons.dart';
import '../widgets/common/content_state.dart';
import '../widgets/home/home_catalog_cards.dart';
import '../widgets/home/home_search_bar.dart';
import '../widgets/home/home_style.dart';
import 'bundle_detail_view.dart';

enum _CatalogFilter {
  all('Semua'),
  available('Tersedia'),
  preOrder('Pre-Order'),
  bundles('Paket Bundling');

  const _CatalogFilter(this.label);

  final String label;
}

class ProductCatalogView extends StatelessWidget {
  const ProductCatalogView({super.key, this.initialSearch = ''});

  final String initialSearch;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ProductController()),
      ChangeNotifierProvider(create: (_) => BundleController()),
    ],
    child: _CatalogContents(initialSearch: initialSearch),
  );
}

class _CatalogContents extends StatefulWidget {
  const _CatalogContents({required this.initialSearch});

  final String initialSearch;

  @override
  State<_CatalogContents> createState() => _CatalogContentsState();
}

class _CatalogContentsState extends State<_CatalogContents> {
  late final _search = TextEditingController(text: widget.initialSearch);
  final _results = ScrollController();
  _CatalogFilter _filter = _CatalogFilter.all;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _results.dispose();
    super.dispose();
  }

  void _scheduleSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _submit(value));
  }

  void _submit(String value) {
    _debounce?.cancel();
    _resetScroll();
    context.read<ProductController>().searchProducts(value.trim());
    context.read<BundleController>().search(value.trim());
  }

  Future<void> _refresh() {
    _debounce?.cancel();
    final query = _search.text.trim();
    final products = context.read<ProductController>();
    final bundles = context.read<BundleController>();
    return Future.wait([
      products.searchProducts(query),
      bundles.search(query, refresh: true),
    ]);
  }

  void _resetScroll() {
    if (_results.hasClients) _results.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductController>();
    final bundles = context.watch<BundleController>();
    final showProducts = _filter != _CatalogFilter.bundles;
    final showBundles = _filter != _CatalogFilter.preOrder;
    final List<ProductModel> visibleProducts = showProducts
        ? products.products
              .where(
                (product) => switch (_filter) {
                  _CatalogFilter.available => product.variants.any(
                    (variant) => variant.stock > 0,
                  ),
                  _CatalogFilter.preOrder => product.variants.any(
                    product.isPreOrder,
                  ),
                  _ => true,
                },
              )
              .toList()
        : const [];
    final List<BundleModel> visibleBundles = !showBundles
        ? const []
        : _filter == _CatalogFilter.available
        ? bundles.bundles
              .where(
                (bundle) => bundle.variants.any((variant) => variant.stock > 0),
              )
              .toList()
        : bundles.bundles;
    final count = visibleProducts.length + visibleBundles.length;
    final loading =
        (showProducts && products.isLoading) ||
        (showBundles && bundles.isLoading);
    final productError = showProducts ? products.errorMessage : null;
    final bundleError = showBundles ? bundles.errorMessage : null;
    final moreProducts = showProducts && products.canLoadMore;
    final moreBundles = showBundles && bundles.canLoadMore;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        toolbarHeight: 65,
        titleSpacing: 16,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
        title: Row(
          spacing: 8,
          children: [
            const CatalogBackButton(),
            Expanded(
              child: HomeSearchBar(
                controller: _search,
                onChanged: _scheduleSearch,
                onSubmitted: _submit,
              ),
            ),
            const CatalogCartButton(),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _results,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final filter in _CatalogFilter.values)
                        Semantics(
                          selected: filter == _filter,
                          child: FilledButton(
                            onPressed: () {
                              _resetScroll();
                              setState(() => _filter = filter);
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: filter == _filter
                                  ? HomeStyle.orange
                                  : HomeStyle.surface,
                              foregroundColor: HomeStyle.ink,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              minimumSize: const Size(0, 48),
                              textStyle: HomeStyle.text(
                                13,
                                weight: FontWeight.w600,
                              ),
                            ),
                            child: Text(filter.label),
                          ),
                        ),
                      OutlinedButton(
                        onPressed: _refresh,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: const StadiumBorder(),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          foregroundColor: HomeStyle.ink,
                        ),
                        child: Row(
                          spacing: 4,
                          children: [
                            Text(
                              'Terbaru',
                              style: HomeStyle.text(
                                13,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    'Menampilkan $count produk',
                    style: HomeStyle.text(13, color: HomeStyle.muted),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final columns = scale > 1.45
                      ? 1
                      : (constraints.crossAxisExtent / 171).round().clamp(1, 5);
                  final width =
                      (constraints.crossAxisExtent - 16 * (columns - 1)) /
                      columns;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent:
                          width.clamp(0, 260) +
                          109 +
                          110 * (scale - 1).clamp(0, 3),
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      if (index < visibleProducts.length) {
                        final product = visibleProducts[index];
                        return HomeProductCard(
                          key: ValueKey('product-${product.id}'),
                          product: product,
                          catalog: true,
                        );
                      }
                      final bundle =
                          visibleBundles[index - visibleProducts.length];
                      final variants = bundle.variants;
                      final components =
                          variants.firstOrNull?.components.fold(
                            0,
                            (sum, item) => sum + item.quantity,
                          ) ??
                          0;
                      final price = variants.isEmpty
                          ? null
                          : variants
                                .map((variant) => variant.price)
                                .reduce((a, b) => a < b ? a : b);
                      final soldOut =
                          variants.isNotEmpty &&
                          variants.every((variant) => variant.stock <= 0);
                      return CatalogGridCard(
                        key: ValueKey('bundle-${bundle.id}'),
                        name: bundle.name,
                        image: bundle.imageUrl,
                        badge: soldOut
                            ? 'Stok Habis'
                            : components > 0 && variants.length == 1
                            ? 'Bundling • $components Item'
                            : 'Bundling',
                        badgeColor: soldOut
                            ? const Color(0xFFFEE2E2)
                            : HomeStyle.peach,
                        price: price == null ? null : formatRupiah(price),
                        muted: soldOut,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                BundleDetailView(bundleId: bundle.id),
                          ),
                        ),
                      );
                    }, childCount: count),
                  );
                },
              ),
            ),
            if (loading)
              const SliverToBoxAdapter(
                child: ContentLoading(label: 'Memuat katalog'),
              ),
            if (!loading &&
                count == 0 &&
                productError == null &&
                bundleError == null)
              SliverToBoxAdapter(
                child: ContentState(
                  icon: Icons.search_off_rounded,
                  message: moreProducts || moreBundles
                      ? 'Belum ada hasil di halaman yang dimuat.'
                      : 'Produk tidak ditemukan.',
                ),
              ),
            if (productError != null ||
                bundleError != null ||
                moreProducts ||
                moreBundles)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (productError != null)
                        Text(
                          productError,
                          style: HomeStyle.text(13, color: HomeStyle.muted),
                        ),
                      if (bundleError != null)
                        Text(
                          bundleError,
                          style: HomeStyle.text(13, color: HomeStyle.muted),
                        ),
                      if (moreProducts)
                        TextButton(
                          onPressed: products.loadMore,
                          child: Text(
                            productError == null
                                ? 'Muat produk lainnya'
                                : 'Coba muat produk lagi',
                          ),
                        ),
                      if (moreBundles)
                        TextButton(
                          onPressed: () => bundles.load(),
                          child: Text(
                            bundleError == null
                                ? 'Muat paket lainnya'
                                : 'Coba muat paket lagi',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}
