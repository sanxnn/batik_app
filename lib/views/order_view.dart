import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/order_controller.dart';
import '../models/order_model.dart';
import '../widgets/checkout/checkout_panel.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/common/content_state.dart';
import '../widgets/home/home_search_bar.dart';
import '../widgets/home/home_style.dart';
import '../widgets/orders/lifecycle_badge.dart';
import 'order_detail_view.dart';
import 'refund_history_view.dart';
import 'refund_view.dart';

enum _OrderFilter {
  all('Semua', {}),
  unpaid('Menunggu Bayar', {'pending_payment'}),
  processing('Diproses', {'paid', 'processing', 'packing'}),
  shipped('Dikirim', {'shipped'}),
  completed('Selesai', {'completed'}),
  cancelled('Dibatalkan', {'cancelled'});

  const _OrderFilter(this.label, this.statuses);

  final String label;
  final Set<String> statuses;
}

class OrderView extends StatefulWidget {
  const OrderView({super.key});

  @override
  State<OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<OrderView> {
  final _search = TextEditingController();
  _OrderFilter _filter = _OrderFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderController>().load(refresh: true);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(OrderModel order, {bool payment = false}) async {
    FocusScope.of(context).unfocus();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailView(
          orderId: order.id,
          initialOrder: order,
          checkoutPaymentStep: payment,
        ),
      ),
    );
  }

  Future<void> _refund(OrderModel order) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RefundView(orderId: order.id, order: order),
      ),
    );
    if (mounted) await context.read<OrderController>().refreshDetail(order.id);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OrderController>();
    final query = _search.text.trim().toLowerCase();
    final visible = controller.orders.where((order) {
      final statusMatches =
          _filter.statuses.isEmpty || _filter.statuses.contains(order.status);
      return statusMatches &&
          (order.number.toLowerCase().contains(query) ||
              order.items.any(
                (item) => item.name.toLowerCase().contains(query),
              ));
    }).toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          'Pesanan Saya',
          style: HomeStyle.text(18, weight: FontWeight.w700),
        ),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Riwayat refund',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RefundHistoryView()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => controller.load(refresh: true),
        child: CustomScrollView(
          key: const PageStorageKey('orders-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    HomeSearchBar(
                      controller: _search,
                      hint: 'Cari nomor pesanan atau produk',
                      label: 'Cari pesanan',
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => setState(() {}),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final filter in _OrderFilter.values)
                            Semantics(
                              selected: filter == _filter,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: filter == _filter
                                      ? HomeStyle.orange
                                      : HomeStyle.surface,
                                  foregroundColor: HomeStyle.ink,
                                  minimumSize: const Size(0, 48),
                                  shape: const StadiumBorder(),
                                  textStyle: HomeStyle.text(
                                    13,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () =>
                                    setState(() => _filter = filter),
                                child: Text(filter.label),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.separated(
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, index) => _orderCard(context, visible[index]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (controller.isLoading)
                      const ContentLoading(label: 'Memuat pesanan')
                    else if (controller.errorMessage case final error?)
                      ContentState(
                        icon: Icons.sync_problem_rounded,
                        message: error,
                        onRetry: () =>
                            controller.load(refresh: controller.orders.isEmpty),
                      )
                    else if (visible.isEmpty)
                      ContentState(
                        icon: Icons.receipt_long_outlined,
                        message:
                            controller.orders.isEmpty && !controller.canLoadMore
                            ? 'Belum ada pesanan'
                            : controller.canLoadMore
                            ? 'Tidak ada hasil pada halaman yang sudah dimuat.'
                            : 'Pesanan tidak ditemukan.',
                      ),
                    if (controller.canLoadMore &&
                        controller.errorMessage == null)
                      TextButton(
                        onPressed: () => controller.load(),
                        child: const Text('Muat pesanan berikutnya'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderCard(BuildContext context, OrderModel order) {
    final first = order.items.firstOrNull;
    final date = order.createdAt?.toLocal();
    final heading = date == null
        ? order.number
        : '${MaterialLocalizations.of(context).formatShortDate(date)} • ${order.number}';
    final canPay =
        order.status == 'pending_payment' && order.paymentStatus != 'success';
    final (action, callback) = canPay
        ? ('Lanjut Bayar', () => _open(order, payment: true))
        : order.canComplete
        ? ('Konfirmasi Terima', () => _open(order))
        : order.canRequestRefund
        ? ('Ajukan Refund', () => _refund(order))
        : ('Lihat Detail', () => _open(order));
    return CheckoutPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  heading,
                  style: HomeStyle.text(14, weight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Lihat detail ${order.number}',
                onPressed: () => _open(order),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OrderStatusBadge(status: order.status),
              if (order.paymentStatus == 'success')
                const LifecycleBadge(
                  label: 'Lunas',
                  icon: Icons.check_circle_outline,
                  tone: LifecycleTone.positive,
                ),
            ],
          ),
          if (first != null) ...[
            Text(
              first.name,
              style: HomeStyle.text(15, weight: FontWeight.w600),
            ),
            Text(
              order.items.length > 1
                  ? '+${order.items.length - 1} produk lainnya'
                  : '${first.variant} • ${first.quantity}×',
              style: HomeStyle.text(13, color: HomeStyle.muted),
            ),
          ] else if (order.isCustomOrder)
            Text('Pesanan Custom', style: HomeStyle.text(14)),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          CheckoutAmount('Total', order.total, strong: true),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              style: AddressFooter.buttonStyle,
              onPressed: callback,
              child: Text(action),
            ),
          ),
        ],
      ),
    );
  }
}
