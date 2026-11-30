import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/cart_controller.dart';
import '../models/cart_model.dart';
import '../widgets/cart/cart_item_card.dart';
import '../widgets/cart/cart_summary.dart';
import '../widgets/common/content_state.dart';
import '../widgets/catalog/catalog_header_buttons.dart';
import '../widgets/home/home_style.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/stitch/stitch_symbols.dart';
import 'checkout_view.dart';

class CartView extends StatefulWidget {
  const CartView({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CartController>().fetchCart();
    });
  }

  Future<void> _remove([CartItemModel? item]) async {
    final clearing = item == null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(clearing ? 'Kosongkan keranjang?' : 'Hapus produk?'),
        content: Text(
          clearing
              ? 'Semua barang akan dihapus dari keranjang.'
              : '${item.variant.product.name} akan dihapus dari keranjang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(
              clearing ? 'Kosongkan' : 'Hapus',
              style: TextStyle(color: Theme.of(dialog).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final cart = context.read<CartController>();
    if (cart.isUpdating || cart.isLoading) return;
    final success = clearing
        ? await cart.clearCart()
        : await cart.removeItem(item.id);
    if (!mounted) return;
    _message(
      success
          ? (clearing ? 'Keranjang dikosongkan.' : 'Produk dihapus.')
          : cart.errorMessage ?? 'Keranjang gagal diperbarui.',
    );
  }

  Future<void> _quantity(CartItemModel item, int quantity) async {
    final cart = context.read<CartController>();
    if (cart.isUpdating || cart.isLoading) return;
    final success = await cart.updateQuantity(
      itemId: item.id,
      quantity: quantity,
    );
    if (mounted && !success) {
      _message(cart.errorMessage ?? 'Jumlah gagal diperbarui.');
    }
  }

  void _message(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final busy = cart.isUpdating || cart.isLoading;
    final hasStockConflict = cart.items.any((item) => item.exceedsStock);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        toolbarHeight: 64,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
        automaticallyImplyLeading: false,
        title: Row(
          spacing: 8,
          children: [
            if (Navigator.canPop(context)) const CatalogBackButton(),
            Flexible(
              child: Text(
                cart.isEmpty ? 'Keranjang' : 'Keranjang (${cart.totalItems})',
                maxLines: 2,
                style: HomeStyle.text(18, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: [
          if (!cart.isEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: StitchStyle.error,
                  textStyle: HomeStyle.text(13, weight: FontWeight.w600),
                ),
                onPressed: busy ? null : _remove,
                child: const Text('Kosongkan'),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (!cart.isUpdating && !cart.isLoading) await cart.fetchCart();
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: StitchStyle.pagePadding,
          itemCount: cart.isEmpty
              ? 1
              : cart.items.length + (hasStockConflict || busy ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            if (cart.isEmpty) {
              if (busy) return const ContentLoading(label: 'Memuat keranjang');
              if (cart.errorMessage case final error?) {
                return ContentState(
                  icon: Icons.sync_problem_rounded,
                  message: error,
                  onRetry: cart.fetchCart,
                );
              }
              return Column(
                children: [
                  const ContentState(
                    icon: Icons.shopping_bag_outlined,
                    message: 'Keranjang masih kosong.',
                  ),
                  OutlinedButton(
                    onPressed: widget.onBrowse,
                    child: const Text('Lihat katalog'),
                  ),
                ],
              );
            }
            final hasHeader = hasStockConflict || busy;
            if (hasHeader && index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasStockConflict)
                    Semantics(
                      liveRegion: true,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              const Icon(
                                StitchSymbols.warning,
                                size: 20,
                                color: StitchStyle.warning,
                              ),
                              Expanded(
                                child: Text(
                                  'Beberapa stok komponen diperbarui oleh server. Periksa kembali jumlah pesanan Anda.',
                                  style: HomeStyle.text(13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (busy)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Memperbarui keranjang',
                    ),
                ],
              );
            }
            final item = cart.items[hasHeader ? index - 1 : index];
            return CartItemCard(
              key: ValueKey(item.id),
              item: item,
              isUpdating: busy,
              onQuantityChanged: (value) => _quantity(
                item,
                item.exceedsStock && item.variant.stock > 0
                    ? item.variant.stock
                    : value,
              ),
              onDelete: () => _remove(item),
            );
          },
        ),
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : CartSummary(
              totalPrice: cart.totalPrice,
              onCheckout: busy || hasStockConflict
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const CheckoutView(),
                      ),
                    ),
            ),
    );
  }
}
