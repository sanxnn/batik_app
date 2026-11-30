import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../common/address_chrome.dart';
import '../common/form_error.dart';
import '../home/home_style.dart';
import '../stitch/stitch_style.dart';
import '../stitch/stitch_symbols.dart';
import '../orders/lifecycle_badge.dart';
import 'checkout_panel.dart';

class CheckoutPaymentView extends StatelessWidget {
  const CheckoutPaymentView({
    super.key,
    required this.order,
    required this.busy,
    required this.launchingPayment,
    required this.onPay,
    required this.onRefresh,
    required this.onCancel,
    required this.onCopy,
    required this.onDetails,
    this.refreshError,
  });

  final OrderModel order;
  final bool busy;
  final bool launchingPayment;
  final String? refreshError;
  final VoidCallback onPay;
  final VoidCallback onRefresh;
  final VoidCallback onCancel;
  final VoidCallback onCopy;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final pending =
        order.status == 'pending_payment' && order.paymentStatus != 'success';
    final payment = switch (order.paymentStatus) {
      'success' => 'Berhasil',
      'pending' => 'Menunggu Pembayaran',
      'failed' => 'Gagal',
      'expire' => 'Kedaluwarsa',
      _ => 'Belum tersedia',
    };
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const AddressAppBar(title: 'Pembayaran Pesanan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: [
          if (busy)
            const LinearProgressIndicator(
              semanticsLabel: 'Memperbarui pembayaran',
            ),
          if (refreshError case final message?) FormError(message),
          StitchPanel(
            radius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  'Nomor Pesanan',
                  style: HomeStyle.text(13, color: HomeStyle.muted),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.number,
                        style: HomeStyle.text(18, weight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Salin nomor pesanan',
                      onPressed: onCopy,
                      icon: const Icon(StitchSymbols.contentCopy, size: 20),
                    ),
                  ],
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                Wrap(
                  runSpacing: 8,
                  spacing: 16,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Pesanan',
                          style: HomeStyle.text(13, color: HomeStyle.muted),
                        ),
                        const SizedBox(height: 4),
                        OrderStatusBadge(status: order.status),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Pembayaran',
                          style: HomeStyle.text(13, color: HomeStyle.muted),
                        ),
                        const SizedBox(height: 4),
                        StitchPill(
                          payment,
                          color: switch (order.paymentStatus) {
                            'success' => StitchStyle.successTint,
                            'failed' || 'expire' => StitchStyle.errorTint,
                            'pending' => StitchStyle.warningTint,
                            _ => StitchStyle.variant,
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          StitchPanel(
            color: Colors.white,
            radius: 16,
            outlined: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Text(
                  'Rincian Biaya Akhir',
                  style: HomeStyle.text(18, weight: FontWeight.w700),
                ),
                CheckoutAmount('Subtotal Produk', order.subtotal),
                if (order.dateDiscount case final discount? when discount > 0)
                  CheckoutAmount('Promo Tanggal', -discount),
                if (order.voucherDiscount case final discount?
                    when discount > 0)
                  CheckoutAmount('Potongan Voucher', -discount),
                if (order.dateDiscount == null &&
                    order.voucherDiscount == null &&
                    order.discount > 0)
                  CheckoutAmount('Potongan', -order.discount),
                CheckoutAmount(
                  order.courier?.isNotEmpty == true
                      ? 'Ongkos Kirim (${order.courier})'
                      : 'Ongkos Kirim',
                  order.shippingCost,
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                CheckoutAmount('Total Akhir', order.total, strong: true),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (pending) ...[
            FilledButton(
              style: AddressFooter.buttonStyle,
              onPressed: busy ? null : onPay,
              child: Text(
                launchingPayment
                    ? 'Membuka Midtrans…'
                    : 'Bayar Sekarang via Midtrans',
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            icon: const Icon(StitchSymbols.refresh),
            onPressed: busy ? null : onRefresh,
            label: const Text('Cek Status Pembayaran'),
          ),
          if (pending)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: busy ? null : onCancel,
              child: const Text('Batalkan Pesanan'),
            ),
          TextButton(
            onPressed: busy ? null : onDetails,
            child: const Text('Lihat Detail Pesanan'),
          ),
        ],
      ),
    );
  }
}
