import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/bundle_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/product_controller.dart';
import '../models/category_model.dart';
import '../widgets/common/content_state.dart';
import '../widgets/home/home_search_bar.dart';
import '../widgets/home/home_style.dart';
import '../widgets/home/home_catalog_cards.dart';
import '../widgets/product/product_card.dart';
import 'custom_order_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key, required this.onCart, required this.onOrders});

  final VoidCallback onCart;
  final VoidCallback onOrders;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _search = TextEditingController();
  final _catalogHeading = GlobalKey();
  final _bundleHeading = GlobalKey();
  Timer? _debounce;
  bool _showAll = false;
  bool _bundleFilter = false;
  bool _initialLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh() async {
    _debounce?.cancel();
    final products = context.read<ProductController>();
    final bundles = context.read<BundleController>();
    try {
      await Future.wait([
        products.fetchInitialData(),
        bundles.load(refresh: true),
      ]);
    } finally {
      if (mounted && _initialLoading) setState(() => _initialLoading = false);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _submit(String value) {
    _debounce?.cancel();
    final query = value.trim();
    final products = context.read<ProductController>();
    final category = products.categories
        .where((item) => item.id == products.selectedCategoryId)
        .firstOrNull;
    if (category == null || category.slug == 'bundling') {
      context.read<BundleController>().search(query);
    }
    if (!_bundleFilter) products.searchProducts(query);
  }

  void _select(CategoryModel? category) {
    _debounce?.cancel();
    _search.clear();
    context.read<BundleController>().search('');
    final controller = context.read<ProductController>();
    setState(() {
      _bundleFilter = false;
      if (category == null) _showAll = false;
    });
    if (category == null) {
      controller.resetFilters();
    } else {
      controller.selectCategory(category.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductController>();
    final bundles = context.watch<BundleController>();
    final category = products.categories
        .where((item) => item.id == products.selectedCategoryId)
        .firstOrNull;
    final showBundles =
        _bundleFilter ||
        category?.slug == 'bundling' ||
        (category == null &&
            (products.searchQuery.isEmpty ||
                bundles.bundles.isNotEmpty ||
                bundles.isLoading ||
                bundles.errorMessage != null));
    final bundleOnly = _bundleFilter || category?.slug == 'bundling';
    final isOverview =
        category == null &&
        products.searchQuery.isEmpty &&
        !_showAll &&
        !bundleOnly;
    final items = isOverview
        ? products.products.take(4).toList()
        : products.products;
    final cartCount = context.select((CartController cart) => cart.totalItems);
    final loadingProducts = products.isLoading || _initialLoading;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 64,
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
        titleSpacing: 12,
        title: HomeSearchBar(
          controller: _search,
          onChanged: (query) {
            _debounce?.cancel();
            _debounce = Timer(
              const Duration(milliseconds: 350),
              () => _submit(query),
            );
          },
          onSubmitted: _submit,
        ),
        actions: [
          _headerButton('bell', 'Pembaruan pesanan', widget.onOrders),
          const SizedBox(width: 8),
          _headerButton('cart', 'Keranjang', widget.onCart, count: cartCount),
          const SizedBox(width: 16),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          key: const PageStorageKey('catalog-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (category == null &&
                        products.searchQuery.isEmpty &&
                        !bundleOnly) ...[
                      _hero(),
                      const SizedBox(height: 24),
                      _quickActions(context),
                      const SizedBox(height: 24),
                    ],
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filter(
                            'Semua',
                            category == null && !bundleOnly,
                            () => _select(null),
                          ),
                          for (final item in products.categories)
                            _filter(
                              item.name,
                              category?.id == item.id,
                              () => _select(item),
                            ),
                          if (!products.categories.any(
                            (item) => item.slug == 'bundling',
                          ))
                            _filter('Bundling', _bundleFilter, _openBundles),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!bundleOnly) ...[
              SliverToBoxAdapter(
                child: _heading(
                  key: _catalogHeading,
                  title: products.searchQuery.isNotEmpty
                      ? 'Hasil pencarian produk'
                      : (category?.name ??
                            (isOverview
                                ? 'Rekomendasi Produk'
                                : 'Katalog Produk')),
                  action: isOverview
                      ? TextButton(
                          onPressed: _openCatalog,
                          style: TextButton.styleFrom(
                            foregroundColor: HomeStyle.link,
                            textStyle: HomeStyle.text(
                              13,
                              weight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Lihat Semua'),
                        )
                      : null,
                ),
              ),
              if (products.products.isEmpty && loadingProducts)
                SliverToBoxAdapter(
                  child: Semantics(liveRegion: true, label: 'Memuat produk'),
                ),
              if (products.products.isEmpty && !loadingProducts)
                SliverToBoxAdapter(
                  child: ContentState(
                    icon: products.errorMessage == null
                        ? Icons.search_off_rounded
                        : Icons.sync_problem_rounded,
                    message:
                        products.errorMessage ??
                        'Produk reguler tidak ditemukan.',
                    onRetry: products.errorMessage == null ? null : _refresh,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: textScale > 1.45 ? 440 : 200,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent:
                          278 + 110 * (textScale - 1).clamp(0, 2).toDouble(),
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, index) => products.products.isEmpty
                          ? const _CatalogSkeleton()
                          : isOverview
                          ? HomeProductCard(product: items[index])
                          : ProductCard(product: items[index]),
                      childCount: products.products.isEmpty ? 4 : items.length,
                      semanticIndexCallback: (_, index) =>
                          products.products.isEmpty ? null : index,
                    ),
                  ),
                ),
              if (!isOverview &&
                  products.products.isNotEmpty &&
                  (products.isLoading || products.canLoadMore))
                SliverToBoxAdapter(
                  child: Center(
                    child: products.isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(
                              semanticsLabel: 'Memuat produk lainnya',
                            ),
                          )
                        : TextButton(
                            onPressed: products.canLoadMore
                                ? products.loadMore
                                : null,
                            child: Text(
                              products.errorMessage != null
                                  ? 'Coba muat lagi'
                                  : 'Muat produk lainnya',
                            ),
                          ),
                  ),
                ),
            ],
            if (showBundles)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    key: _bundleHeading,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        bundleOnly
                            ? 'Paket Bundling'
                            : 'Paket Bundling Pilihan',
                        style: HomeStyle.text(18, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      if (bundles.bundles.isEmpty)
                        if (bundles.isLoading)
                          const ContentLoading(label: 'Memuat paket')
                        else
                          ContentState(
                            icon: bundles.errorMessage == null
                                ? Icons.inventory_2_outlined
                                : Icons.sync_problem_rounded,
                            message: bundles.errorMessage ?? 'Belum ada paket.',
                            onRetry: bundles.errorMessage == null
                                ? null
                                : () => bundles.load(refresh: true),
                          ),
                      for (final bundle
                          in isOverview
                              ? bundles.bundles.take(1)
                              : bundles.bundles)
                        HomeBundleCard(bundle: bundle),
                      if (bundles.bundles.isNotEmpty && bundles.isLoading)
                        const ContentLoading(label: 'Memuat paket lainnya'),
                      if (!isOverview &&
                          bundles.bundles.isNotEmpty &&
                          bundles.canLoadMore)
                        TextButton(
                          onPressed: () => bundles.load(),
                          child: Text(
                            bundles.errorMessage != null
                                ? 'Coba muat lagi'
                                : 'Muat paket lainnya',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
    );
  }

  void _openCatalog() {
    setState(() => _showAll = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollTo(_catalogHeading);
    });
  }

  void _openBundles() {
    final products = context.read<ProductController>();
    final category = products.categories
        .where((item) => item.slug == 'bundling')
        .firstOrNull;
    _select(category);
    setState(() {
      _bundleFilter = category == null;
      _showAll = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollTo(_bundleHeading);
    });
  }

  Widget _heading({required Key key, required String title, Widget? action}) =>
      Padding(
        key: key,
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: HomeStyle.text(18, weight: FontWeight.w700),
              ),
            ),
            ?action,
          ],
        ),
      );

  Widget _filter(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Semantics(
      selected: selected,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: selected ? HomeStyle.orange : HomeStyle.surface,
          foregroundColor: HomeStyle.ink,
          shape: const StadiumBorder(),
          textStyle: HomeStyle.text(13, weight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    ),
  );

  Widget _headerButton(
    String icon,
    String label,
    VoidCallback action, {
    int count = 0,
  }) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: HomeStyle.orange,
      textColor: HomeStyle.ink,
      label: Text(count > 99 ? '99+' : '$count'),
      child: IconButton(
        tooltip: count > 0 ? '$label, $count item' : label,
        onPressed: action,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(48),
          backgroundColor: HomeStyle.surface,
        ),
        icon: HomeStyle.icon(icon),
      ),
    );
  }

  Widget _hero() => SizedBox(
    width: double.infinity,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: HomeStyle.peach,
        child: Stack(
          children: [
            Positioned(right: 0, bottom: 0, child: HomeStyle.icon('motif')),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Koleksi Pilihan &\nPaket Bundling',
                    style: HomeStyle.text(
                      24,
                      weight: FontWeight.w700,
                    ).copyWith(height: 1.2, letterSpacing: -0.48),
                  ),
                  const SizedBox(height: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      'Katalog reguler, pre-order batik, dan pesanan custom',
                      style: HomeStyle.text(14, color: HomeStyle.muted),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _openCatalog,
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeStyle.charcoal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: const StadiumBorder(),
                      textStyle: HomeStyle.text(15, weight: FontWeight.w600),
                    ),
                    child: const Text('Jelajahi Koleksi'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _quickActions(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Expanded(
          child: _QuickAction(
            icon: 'bundle',
            title: 'Paket Bundling Hemat',
            subtitle: 'Lihat pilihan paket',
            onTap: _openBundles,
          ),
        ),
        Expanded(
          child: _QuickAction(
            icon: 'custom',
            title: 'Pesan\nCustom Batik',
            subtitle: 'Sesuai spesifikasi Anda',
            dark: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const CustomOrderView()),
            ),
          ),
        ),
      ],
    ),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.dark = false,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) => Material(
    color: dark ? HomeStyle.charcoal : HomeStyle.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: dark ? HomeStyle.orange : HomeStyle.peach,
                borderRadius: BorderRadius.circular(dark ? 16 : 12),
              ),
              child: HomeStyle.icon(icon),
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: HomeStyle.text(
                    15,
                    weight: FontWeight.w600,
                    color: dark ? Colors.white : HomeStyle.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: HomeStyle.text(
                    13,
                    color: dark ? Colors.white70 : HomeStyle.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _CatalogSkeleton extends StatelessWidget {
  const _CatalogSkeleton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Container(
            margin: const EdgeInsets.all(12),
            height: 16,
            width: 84,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ),
    );
  }
}
