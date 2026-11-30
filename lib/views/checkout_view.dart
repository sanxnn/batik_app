import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/address_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/order_controller.dart';
import '../core/utils/api_error.dart';
import '../models/address_model.dart';
import '../models/cart_model.dart';
import '../models/order_model.dart';
import '../services/order_service.dart';
import '../widgets/auth/auth_button.dart';
import '../widgets/checkout/checkout_panel.dart';
import '../widgets/catalog/catalog_image.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/home/home_style.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/common/form_error.dart';
import 'address_view.dart';
import 'order_detail_view.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _voucher = TextEditingController();
  final _notes = TextEditingController();
  int? _addressId;
  VoucherPreview? _preview;
  CartModel? _previewCart;
  String? _voucherError;
  String? _orderError;
  bool _loadingAddresses = true;
  bool _checkingVoucher = false;
  bool _submitting = false;
  ({int addressId, String? voucher, String notes, String key})?
  _pendingCheckout;

  bool get _submissionUncertain => _pendingCheckout != null;

  String _checkoutKey() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  bool get _busy => _checkingVoucher || _submitting;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAddresses();
    });
  }

  @override
  void dispose() {
    _voucher.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadAddresses() async {
    final controller = context.read<AddressController>();
    setState(() => _loadingAddresses = true);
    await controller.fetchAddresses();
    if (!mounted) return;
    setState(() {
      _loadingAddresses = false;
      if (_selectedAddress(controller) == null) {
        _addressId =
            controller.primaryAddress?.id ??
            controller.addresses.firstOrNull?.id;
      }
    });
  }

  AddressModel? _selectedAddress(AddressController addresses) =>
      addresses.addresses.where((item) => item.id == _addressId).firstOrNull;

  Future<void> _manageAddresses() async {
    final selected = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddressView(selectForCheckout: true, selectedId: _addressId),
      ),
    );
    if (!mounted) return;
    if (selected != null) setState(() => _addressId = selected);
    await _loadAddresses();
  }

  Future<bool> _checkVoucher() async {
    final code = _voucher.text.trim();
    if (_checkingVoucher || code.isEmpty) return false;
    if (code.length > 50) {
      setState(() => _voucherError = 'Kode voucher maksimal 50 karakter.');
      return false;
    }
    final cart = context.read<CartController>();
    if (cart.isEmpty || cart.isLoading || cart.isUpdating) return false;
    final cartSnapshot = cart.cart;
    final service = context.read<OrderController>().service;
    setState(() {
      _checkingVoucher = true;
      _preview = null;
      _voucherError = null;
    });
    try {
      final result = await service.validateVoucher(code);
      if (!mounted) return false;
      if (!identical(cartSnapshot, cart.cart)) {
        setState(
          () => _voucherError = 'Keranjang berubah. Periksa voucher lagi.',
        );
        return false;
      }
      setState(() {
        _preview = result;
        _previewCart = cartSnapshot;
      });
      return true;
    } catch (error) {
      if (mounted) setState(() => _voucherError = apiErrorMessage(error));
      return false;
    } finally {
      if (mounted) setState(() => _checkingVoucher = false);
    }
  }

  Future<void> _checkout() async {
    final cart = context.read<CartController>();
    final addresses = context.read<AddressController>();
    final orders = context.read<OrderController>();
    final address = _selectedAddress(addresses);
    if (_busy ||
        _submissionUncertain ||
        orders.isSaving ||
        cart.isEmpty ||
        cart.isLoading ||
        cart.isUpdating ||
        cart.items.any((item) => item.exceedsStock) ||
        address == null ||
        addresses.errorMessage != null) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _orderError = null;
    });
    try {
      if (_voucher.text.trim().isNotEmpty &&
          (_preview == null || !identical(_previewCart, cart.cart))) {
        if (!await _checkVoucher() || !mounted) return;
      }
      if (_selectedAddress(addresses)?.id != address.id ||
          addresses.errorMessage != null ||
          cart.isEmpty ||
          cart.isLoading ||
          cart.isUpdating ||
          cart.items.any((item) => item.exceedsStock) ||
          (_voucher.text.trim().isNotEmpty &&
              !identical(_previewCart, cart.cart))) {
        setState(
          () => _orderError = 'Alamat atau keranjang berubah. Periksa pesanan sebelum melanjutkan.',
        );
        return;
      }
      await _submitOrder((
        addressId: address.id,
        voucher: _preview?.code,
        notes: _notes.text.trim(),
        key: _checkoutKey(),
      ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _retryCheckout() async {
    final attempt = _pendingCheckout;
    if (_busy || attempt == null || context.read<OrderController>().isSaving) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await _submitOrder(attempt);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitOrder(
    ({int addressId, String? voucher, String notes, String key}) attempt,
  ) async {
    final orders = context.read<OrderController>();
    final cart = context.read<CartController>();
    final result = await orders.checkout(
      addressId: attempt.addressId,
      voucherCode: attempt.voucher,
      notes: attempt.notes,
      idempotencyKey: attempt.key,
    );
    if (!mounted) return;
    if (result == null) {
      setState(() {
        _pendingCheckout = orders.checkoutNeedsVerification ? attempt : null;
        _orderError = orders.errorMessage ?? 'Pesanan gagal dibuat.';
      });
      return;
    }
    cart.clearLocal();
    cart.fetchCart();
    Navigator.pushReplacement<void, void>(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailView(
          orderId: result.order.id,
          initialOrder: result.order,
          checkoutPaymentStep: true,
          initialSnapToken: result.snapToken,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final addresses = context.watch<AddressController>();
    final cart = context.watch<CartController>();
    final orders = context.watch<OrderController>();
    final selected = _selectedAddress(addresses);
    final busy = _busy || orders.isSaving;
    final preview = identical(_previewCart, cart.cart) ? _preview : null;
    final subtotal = preview?.subtotalAfterVoucher ?? cart.totalPrice;
    final stockConflict = cart.items.any((item) => item.exceedsStock);
    final canSubmit =
        !busy &&
        !_submissionUncertain &&
        !_loadingAddresses &&
        addresses.errorMessage == null &&
        selected != null &&
        !cart.isEmpty &&
        !cart.isLoading &&
        !cart.isUpdating &&
        !stockConflict;

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const AddressAppBar(title: 'Checkout'),
        bottomNavigationBar: AddressFooter(
          child: LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 16,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Subtotal Sementara',
                      style: HomeStyle.text(13, color: HomeStyle.muted),
                    ),
                    Text(
                      formatRupiah(subtotal),
                      style: HomeStyle.text(18, weight: FontWeight.w700),
                    ),
                  ],
                ),
                SizedBox(
                  width:
                      box.maxWidth >= 330 &&
                          MediaQuery.textScalerOf(context).scale(15) <= 18
                      ? box.maxWidth * 0.48
                      : box.maxWidth,
                  child: AuthButton(
                    text: _submissionUncertain
                        ? 'Pulihkan Pesanan'
                        : 'Buat Pesanan',
                    style: AddressFooter.buttonStyle,
                    isLoading: _submitting || orders.isSaving,
                    onPressed: _submissionUncertain
                        ? (busy ? null : _retryCheckout)
                        : (canSubmit ? _checkout : null),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: StitchStyle.pagePadding,
          children: [
            CheckoutPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: HomeStyle.link,
                        size: 20,
                      ),
                      Expanded(
                        child: _heading(
                          selected?.isPrimary == true
                              ? 'Alamat Utama'
                              : 'Alamat Pengiriman',
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: HomeStyle.link,
                        ),
                        onPressed: busy || _loadingAddresses
                            ? null
                            : _manageAddresses,
                        child: Text(selected == null ? 'Pilih' : 'Ubah'),
                      ),
                    ],
                  ),
                  if (_loadingAddresses)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Memuat alamat',
                    )
                  else if (addresses.errorMessage case final message?) ...[
                    FormError(message),
                    TextButton(
                      onPressed: busy ? null : _loadAddresses,
                      child: const Text('Coba lagi'),
                    ),
                  ] else if (selected != null) ...[
                    Text(
                      '${selected.recipientName} • ${selected.phone}',
                      style: HomeStyle.text(14, weight: FontWeight.w600),
                    ),
                    Text(
                      _addressText(selected),
                      style: HomeStyle.text(13, color: HomeStyle.muted),
                    ),
                  ] else
                    const Text('Tambahkan alamat untuk melanjutkan.'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (cart.isEmpty && !cart.isLoading)
              const FormError(
                'Keranjang kosong. Kembali ke katalog untuk memilih barang.',
              ),
            if (stockConflict)
              const FormError(
                'Sesuaikan jumlah barang di keranjang sebelum membuat pesanan.',
              ),
            CheckoutPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  _heading('Ringkasan Pesanan'),
                  for (final item in cart.items)
                    Row(
                      spacing: 12,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox.square(
                            dimension: 48,
                            child: CatalogImage(
                              url: item.variant.product.imageUrl,
                              label: item.variant.product.name,
                              placeholderColor: const Color(0xFFEFEFF4),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.variant.product.name,
                                style: HomeStyle.text(
                                  14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${item.variant.isBundle ? 'Bundling • ' : ''}${item.variant.name} • ${item.quantity}×',
                                style: HomeStyle.text(
                                  13,
                                  color: HomeStyle.muted,
                                ),
                              ),
                              Text(
                                formatRupiah(item.subtotal),
                                style: HomeStyle.text(
                                  14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _heading('Kode Voucher (Opsional)'),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(
                  child: TextField(
                    controller: _voucher,
                    enabled: !busy,
                    maxLength: 50,
                    onChanged: (_) => setState(() {
                      _preview = null;
                      _voucherError = null;
                    }),
                    style: StitchStyle.body,
                    decoration: StitchStyle.input('Masukkan kode voucher'),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: HomeStyle.charcoal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: StitchStyle.label,
                  ),
                  onPressed:
                      busy || cart.isEmpty || _voucher.text.trim().isEmpty
                      ? null
                      : _checkVoucher,
                  child: Text(_checkingVoucher ? 'Memeriksa…' : 'Cek'),
                ),
              ],
            ),
            if (_voucherError case final message?)
              FormError(message)
            else if (preview != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Voucher ${preview.code} valid • Potongan ${formatRupiah(preview.discount)}',
                  style: HomeStyle.text(13, color: const Color(0xFF166534)),
                ),
              ),
            const SizedBox(height: 16),
            _heading('Catatan Pesanan'),
            const SizedBox(height: 8),
            TextField(
              controller: _notes,
              enabled: !busy,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Tulis catatan (opsional)',
              ),
            ),
            const SizedBox(height: 20),
            CheckoutPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  _heading('Pratinjau Rincian Biaya'),
                  CheckoutAmount('Subtotal Produk', cart.totalPrice),
                  if (preview != null)
                    CheckoutAmount('Potongan Voucher', -preview.discount),
                  Text(
                    'Ongkir, promo tanggal, dan total akhir dihitung server setelah pesanan dibuat.',
                    style: HomeStyle.text(13, color: HomeStyle.muted),
                  ),
                ],
              ),
            ),
            if (_orderError case final error?) ...[
              const SizedBox(height: 16),
              FormError(error),
              if (_submissionUncertain)
                const Text(
                  'Status pesanan belum pasti. Pulihkan percobaan checkout yang sama.',
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _heading(String label) =>
      Text(label, style: HomeStyle.text(15, weight: FontWeight.w700));

  String _addressText(AddressModel address) => [
    address.detail,
    address.village,
    address.district,
    address.city,
    address.province,
    address.postalCode,
  ].whereType<String>().where((part) => part.isNotEmpty).join(', ');
}
