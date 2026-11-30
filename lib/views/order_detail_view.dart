import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../controllers/order_controller.dart';
import '../core/network/payment_launcher.dart';
import '../models/order_model.dart';
import '../theme/app_theme.dart';
import '../widgets/checkout/checkout_payment_view.dart';
import '../widgets/checkout/checkout_panel.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/home/home_style.dart';
import '../widgets/common/content_state.dart';
import '../widgets/common/form_error.dart';
import '../widgets/orders/lifecycle_badge.dart';
import '../widgets/orders/order_timeline.dart';
import 'refund_view.dart';

class OrderDetailView extends StatefulWidget {
  final int orderId;
  final OrderModel? initialOrder;
  final bool checkoutPaymentStep;
  final String? initialSnapToken;
  const OrderDetailView({
    super.key,
    required this.orderId,
    this.initialOrder,
    this.checkoutPaymentStep = false,
    this.initialSnapToken,
  });

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView>
    with WidgetsBindingObserver {
  OrderModel? _order;
  bool _loading = false;
  bool _launchingPayment = false;
  String? _paymentToken;
  String? _refreshError;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    _paymentToken = widget.initialSnapToken;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted || _loading) return;
    setState(() {
      _loading = true;
      _refreshError = null;
    });
    final controller = context.read<OrderController>();
    final updated = await controller.refreshDetail(widget.orderId);
    if (!mounted) return;
    setState(() {
      _order = updated ?? _order;
      _refreshError = updated == null ? controller.errorMessage : null;
      if (updated != null && updated.status != 'pending_payment') {
        _paymentToken = null;
      }
      _loading = false;
    });
  }

  Future<void> _pay() async {
    if (_launchingPayment ||
        _loading ||
        _order?.status != 'pending_payment' ||
        _order?.paymentStatus == 'success') {
      return;
    }
    if (!PaymentLauncher.isConfigured) {
      _message('Konfigurasi pembayaran belum tersedia.', error: true);
      return;
    }
    final controller = context.read<OrderController>();
    setState(() => _launchingPayment = true);
    try {
      final serverToken = _order?.snapToken;
      final known = serverToken?.isNotEmpty == true
          ? serverToken
          : _paymentToken;
      final token = known?.isNotEmpty == true
          ? known
          : await controller.paymentToken(widget.orderId);
      if (!mounted) return;
      if (token == null || token.isEmpty) {
        final paymentError = controller.errorMessage;
        await _refresh();
        if (!mounted ||
            _order?.status != 'pending_payment' ||
            _order?.paymentStatus == 'success') {
          return;
        }
        _message(
          paymentError ?? 'Pembayaran belum tersedia. Coba lagi.',
          error: true,
        );
        return;
      }
      _paymentToken = token;
      if (!await PaymentLauncher.open(token) && mounted) {
        _message(
          'Halaman pembayaran tidak dapat dibuka. Coba lagi.',
          error: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _message(
          'Halaman pembayaran tidak dapat dibuka. Coba lagi.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _launchingPayment = false);
    }
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text(
          'Pesanan yang dibatalkan tidak dapat dibayar kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan pesanan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final controller = context.read<OrderController>();
    final success = await controller.cancel(widget.orderId);
    if (!mounted) return;
    _message(
      success
          ? 'Pesanan dibatalkan.'
          : controller.errorMessage ?? 'Gagal membatalkan.',
      error: !success,
    );
    _refresh();
  }

  Future<void> _complete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi penerimaan'),
        content: const Text('Konfirmasi setelah paket sudah Anda terima.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pesanan diterima'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final controller = context.read<OrderController>();
    final updated = await controller.complete(widget.orderId);
    if (!mounted) return;
    _message(
      updated != null
          ? 'Penerimaan pesanan dikonfirmasi.'
          : controller.errorMessage ?? 'Gagal mengonfirmasi penerimaan.',
      error: updated == null,
    );
    if (updated != null) setState(() => _order = updated);
    await _refresh();
  }

  Future<void> _openRefund({int? refundId}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => refundId == null
            ? RefundView(orderId: widget.orderId, order: _order)
            : RefundView(refundId: refundId),
      ),
    );
    if (mounted) await _refresh();
  }

  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppTheme.error : AppTheme.success,
      ),
    );
  }

  Future<void> _copyTrackingNumber(String number) async {
    try {
      await Clipboard.setData(ClipboardData(text: number));
      if (mounted) _message('Nomor resi disalin.');
    } catch (_) {
      if (mounted) _message('Nomor resi tidak dapat disalin.', error: true);
    }
  }

  Future<void> _copyOrderNumber(String number) async {
    try {
      await Clipboard.setData(ClipboardData(text: number));
      if (mounted) _message('Nomor pesanan disalin.');
    } catch (_) {
      if (mounted) _message('Nomor pesanan tidak dapat disalin.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final busy =
        _loading ||
        _launchingPayment ||
        context.watch<OrderController>().isSaving;
    if (widget.checkoutPaymentStep && order != null) {
      return CheckoutPaymentView(
        order: order,
        busy: busy,
        launchingPayment: _launchingPayment,
        refreshError: _refreshError,
        onPay: _pay,
        onRefresh: _refresh,
        onCancel: _cancel,
        onCopy: () => _copyOrderNumber(order.number),
        onDetails: () => Navigator.pushReplacement<void, void>(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailView(
              orderId: order.id,
              initialOrder: order,
              initialSnapToken: _paymentToken,
            ),
          ),
        ),
      );
    }
    final payment = switch (order?.paymentStatus) {
      'success' => 'Berhasil',
      'pending' => 'Menunggu pembayaran',
      'failed' => 'Gagal',
      'expire' => 'Kedaluwarsa',
      _ => null,
    };
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AddressAppBar(
        title: 'Detail Pesanan',
        action: IconButton(
          onPressed: busy ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Perbarui status',
        ),
      ),
      bottomNavigationBar:
          order == null || (!order.canComplete && !order.canRequestRefund)
          ? null
          : AddressFooter(
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.end,
                children: [
                  if (order.canRequestRefund)
                    OutlinedButton(
                      onPressed: busy ? null : () => _openRefund(),
                      child: const Text('Ajukan Refund'),
                    ),
                  if (order.canComplete)
                    FilledButton(
                      style: AddressFooter.buttonStyle,
                      onPressed: busy ? null : _complete,
                      child: const Text('Konfirmasi Pesanan Diterima'),
                    ),
                ],
              ),
            ),
      body: order == null
          ? _loading
                ? const ContentLoading(label: 'Memuat detail pesanan')
                : ContentState(
                    icon: Icons.receipt_long_outlined,
                    message: _refreshError ?? 'Pesanan belum tersedia.',
                    onRetry: _refresh,
                  )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (_loading)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Memperbarui pesanan',
                  ),
                if (_refreshError case final message?) FormError(message),
                _section(order.number, [
                  if (order.createdAt case final date?)
                    Text(
                      MaterialLocalizations.of(context)
                          .formatShortDate(date.toLocal()),
                      style: HomeStyle.text(13, color: HomeStyle.muted),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OrderStatusBadge(status: order.status),
                      if (payment != null)
                        LifecycleBadge(
                          label: 'Pembayaran: $payment',
                          icon: Icons.payments_outlined,
                          tone: order.paymentStatus == 'success'
                              ? LifecycleTone.positive
                              : LifecycleTone.neutral,
                        ),
                    ],
                  ),
                  if (order.courier?.isNotEmpty == true)
                    Text('Kurir: ${order.courier}', style: HomeStyle.text(13)),
                  if (order.trackingNumber case final number?
                      when number.isNotEmpty)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        SelectableText(
                          'Resi: $number',
                          style: HomeStyle.text(13, weight: FontWeight.w600),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _copyTrackingNumber(number),
                          icon: const Icon(
                            Icons.content_copy_outlined,
                            size: 18,
                          ),
                          label: const Text('Salin Resi'),
                        ),
                      ],
                    ),
                  if (order.status == 'pending_payment' &&
                      order.paymentStatus != 'success') ...[
                    FilledButton(
                      style: AddressFooter.buttonStyle,
                      onPressed: busy ? null : _pay,
                      child: Text(
                        _launchingPayment
                            ? 'Membuka pembayaran…'
                            : 'Lanjutkan Pembayaran',
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : _cancel,
                      child: const Text('Batalkan Pesanan'),
                    ),
                  ],
                ], highlight: true),
                if (order.shippingAddress != null || order.recipient != null)
                  _section('Alamat Pengiriman', [
                    if (order.recipient != null || order.recipientPhone != null)
                      Text(
                        [order.recipient, order.recipientPhone]
                            .whereType<String>()
                            .where((value) => value.trim().isNotEmpty)
                            .join(' • '),
                        style: HomeStyle.text(14, weight: FontWeight.w600),
                      ),
                    if (order.shippingAddress case final address?)
                      Text(
                        address,
                        style: HomeStyle.text(13, color: HomeStyle.muted),
                      ),
                  ], icon: Icons.location_on_outlined),
                _section('Daftar Produk (${order.items.length})', [
                  if (order.items.isEmpty)
                    Text(
                      order.isCustomOrder
                          ? 'Pesanan custom'
                          : 'Detail produk belum tersedia.',
                    ),
                  for (final item in order.items)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: HomeStyle.text(
                                  14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                [
                                  if (item.variant.isNotEmpty) item.variant,
                                  '${item.quantity}×',
                                ].join(' • '),
                                style: HomeStyle.text(
                                  13,
                                  color: HomeStyle.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: Text(
                            formatRupiah(item.subtotal),
                            textAlign: TextAlign.right,
                            style: HomeStyle.text(14, weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                ]),
                _section('Rincian Pembayaran', [
                  CheckoutAmount('Subtotal Produk', order.subtotal),
                  if (order.dateDiscount case final discount? when discount > 0)
                    CheckoutAmount('Promo Tanggal', -discount),
                  if (order.voucherDiscount case final discount?
                      when discount > 0)
                    CheckoutAmount('Potongan Voucher', -discount),
                  if (order.dateDiscount == null &&
                      order.voucherDiscount == null &&
                      order.discount != 0)
                    CheckoutAmount('Potongan', -order.discount),
                  CheckoutAmount('Ongkos Kirim', order.shippingCost),
                  const Divider(height: 1, color: Color(0xFFE5E7EB)),
                  CheckoutAmount(
                    order.paymentStatus == 'success'
                        ? 'Total Dibayar'
                        : 'Total Pesanan',
                    order.total,
                    strong: true,
                  ),
                ]),
                _section('Perjalanan Pesanan', [
                  OrderTimeline(
                    status: order.status,
                    paymentSucceeded: order.paymentStatus == 'success',
                  ),
                ]),
                if (order.refund != null)
                  _section('Refund', [
                    if (order.refund case final refund?) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: RefundStatusBadge(
                          status: refund.status,
                          label: refund.statusLabel,
                        ),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => _openRefund(refundId: refund.id),
                        child: const Text('Lihat detail refund'),
                      ),
                    ],
                  ]),
              ],
            ),
    );
  }

  Widget _section(
    String title,
    List<Widget> children, {
    bool highlight = false,
    IconData? icon,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: CheckoutPanel(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 8,
            children: [
              if (icon != null) Icon(icon, size: 20, color: HomeStyle.link),
              Expanded(
                child: Text(
                  title,
                  style: HomeStyle.text(18, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    ),
  );
}
