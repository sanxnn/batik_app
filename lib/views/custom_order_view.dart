import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:provider/provider.dart';

import '../controllers/address_controller.dart';
import '../controllers/custom_order_controller.dart';
import '../theme/app_theme.dart';
import '../core/utils/image_files.dart';
import '../models/custom_order_model.dart';
import '../models/order_model.dart';
import '../widgets/auth/auth_button.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/common/content_state.dart';
import '../widgets/checkout/checkout_panel.dart';
import '../widgets/home/home_style.dart';
import '../widgets/common/form_error.dart';
import '../widgets/orders/lifecycle_badge.dart';
import 'address_view.dart';
import 'order_detail_view.dart';

class CustomOrderView extends StatefulWidget {
  const CustomOrderView({super.key});

  @override
  State<CustomOrderView> createState() => _CustomOrderViewState();
}

class _CustomOrderViewState extends State<CustomOrderView> {
  final _description = TextEditingController();
  final _requestForm = GlobalKey<FormState>();
  bool _preparingQuote = false;
  String? _submitError;
  List<XFile> _attachments = [];
  bool _pickingFiles = false;
  bool _showHistory = false;

  Future<List<XFile>> _pickFiles(int limit) async {
    setState(() => _pickingFiles = true);
    try {
      final files = await openFiles(acceptedTypeGroups: [commerceImages]);
      if (!mounted || files.isEmpty) return [];
      if (files.length > limit) {
        _message('Anda dapat memilih maksimal $limit foto.', error: true);
        return [];
      }
      for (final file in files) {
        if (!await isSupportedImage(file, 2 * 1024 * 1024)) {
          if (mounted) {
            _message(
              'Gunakan JPEG, PNG, atau WebP maksimal 2 MB per foto.',
              error: true,
            );
          }
          return [];
        }
      }
      return files;
    } catch (error) {
      if (mounted) _message('Foto tidak dapat dibuka.', error: true);
      return [];
    } finally {
      if (mounted) setState(() => _pickingFiles = false);
    }
  }

  Future<void> _append(CustomOrderModel order) async {
    final files = await _pickFiles(5 - order.attachmentPaths.length);
    if (!mounted || files.isEmpty) return;
    final controller = context.read<CustomOrderController>();
    final success = await controller.addAttachments(order.id, files);
    if (mounted) {
      _message(
        success
            ? 'Lampiran ditambahkan.'
            : controller.errorMessage ?? 'Gagal menambah lampiran.',
        error: !success,
      );
    }
  }

  Future<void> _cancel(CustomOrderModel order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan custom order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final controller = context.read<CustomOrderController>();
    final success = await controller.cancel(order.id);
    if (mounted) {
      _message(
        success
            ? 'Custom order dibatalkan.'
            : controller.errorMessage ?? 'Gagal membatalkan.',
        error: !success,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CustomOrderController>().load(refresh: true);
    });
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_requestForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);
    final text = _description.text.trim();
    final created = await context.read<CustomOrderController>().create(
      text,
      attachments: _attachments,
    );
    if (!mounted) return;
    if (created == null) {
      setState(
        () => _submitError =
            context.read<CustomOrderController>().errorMessage ??
            'Custom order gagal dibuat.',
      );
      return;
    }
    _description.clear();
    setState(() {
      _attachments = [];
      _showHistory = true;
    });
    _message('Permintaan custom order berhasil dikirim.');
  }

  Future<void> _approve(CustomOrderModel order) async {
    if (_preparingQuote) return;
    setState(() => _preparingQuote = true);
    final addresses = context.read<AddressController>();
    try {
      await addresses.fetchAddresses();
      if (!mounted) return;
      if (addresses.errorMessage != null) {
        _message(addresses.errorMessage!, error: true);
        return;
      }
      final selection = await Navigator.push<({int? addressId, String notes})>(
        context,
        MaterialPageRoute(builder: (_) => _QuotationView(order: order)),
      );
      if (!mounted || selection == null) return;
      final addressId = selection.addressId;
      if (addressId == null) {
        await _cancel(order);
        return;
      }
      final controller = context.read<CustomOrderController>();
      final orderId = await controller.approve(
        order.id,
        addressId: addressId,
        notes: selection.notes,
      );
      if (!mounted) return;
      if (orderId == null) {
        _message(
          controller.errorMessage ?? 'Penawaran gagal disetujui.',
          error: true,
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailView(orderId: orderId)),
      );
    } finally {
      if (mounted) setState(() => _preparingQuote = false);
    }
  }

  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppTheme.error : AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CustomOrderController>();
    final busy = controller.isSaving || _pickingFiles || _preparingQuote;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: HomeStyle.surface,
      appBar: const AddressAppBar(title: 'Pesanan Custom Batik'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Ajukan Custom')),
                  ButtonSegment(value: true, label: Text('Riwayat')),
                ],
                selected: {_showHistory},
                onSelectionChanged: busy
                    ? null
                    : (value) => setState(() => _showHistory = value.single),
              ),
            ),
          ),
          Expanded(child: _buildTab(controller, busy, theme)),
        ],
      ),
    );
  }

  Widget _buildTab(
    CustomOrderController controller,
    bool busy,
    ThemeData theme,
  ) {
    return RefreshIndicator(
      onRefresh: () => controller.load(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (!_showHistory)
            Card.outlined(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _requestForm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _description,
                        enabled: !busy,
                        maxLength: 1000,
                        minLines: 4,
                        maxLines: 6,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: (value) => (value?.trim().length ?? 0) < 10
                            ? 'Isi minimal 10 karakter.'
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi & Spesifikasi Batik',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Gambar Referensi (Opsional)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const Text('Maksimal 5 foto · 2 MB per foto'),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: busy || _attachments.length >= 5
                            ? null
                            : () async {
                                final files = await _pickFiles(
                                  5 - _attachments.length,
                                );
                                if (mounted && files.isNotEmpty) {
                                  setState(() => _attachments.addAll(files));
                                }
                              },
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Tambah Foto'),
                      ),
                      for (final file in _attachments)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(file.name),
                          trailing: IconButton(
                            tooltip: 'Hapus lampiran',
                            onPressed: busy
                                ? null
                                : () =>
                                      setState(() => _attachments.remove(file)),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (_submitError case final message?) FormError(message),
                      AuthButton(
                        text: 'Kirim Pengajuan Custom',
                        onPressed: busy ? null : _create,
                        isLoading: controller.isSaving,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_showHistory) ...[
            if (controller.isLoading)
              const LinearProgressIndicator(
                semanticsLabel: 'Memuat custom order',
              )
            else if (controller.orders.isEmpty)
              ContentState(
                icon: Icons.design_services_outlined,
                message: controller.errorMessage ?? 'Belum ada custom order.',
                onRetry: controller.errorMessage == null
                    ? null
                    : () => controller.load(refresh: true),
              ),
            for (final order in controller.orders)
              _requestCard(context, order, busy),
            if (controller.canLoadMore)
              TextButton(
                onPressed: () => controller.load(),
                child: const Text('Muat lainnya'),
              ),
          ],
        ],
      ),
    );
  }

  Widget _requestCard(BuildContext context, CustomOrderModel order, bool busy) {
    final theme = Theme.of(context);
    final (icon, tone) = switch (order.status) {
      'quoted' => (Icons.request_quote_outlined, LifecycleTone.active),
      'approved' => (
        Icons.check_circle_outline_rounded,
        LifecycleTone.positive,
      ),
      'cancelled' ||
      'rejected' => (Icons.cancel_outlined, LifecycleTone.negative),
      _ => (Icons.schedule_rounded, LifecycleTone.neutral),
    };
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        title: Text(order.referenceNumber, style: theme.textTheme.titleSmall),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LifecycleBadge(label: order.statusLabel, icon: icon, tone: tone),
            if (order.estimatedPrice case final price?)
              Text('Penawaran ${formatRupiah(price)}'),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.description),
          if (order.estimatedTime case final time?) Text('Estimasi: $time'),
          if (order.adminNotes case final notes?) Text('Catatan admin: $notes'),
          if (order.attachmentPaths.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, path) in order.attachmentPaths.indexed)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox.square(
                      dimension: 78,
                      child: _AttachmentThumbnail(
                        path: path,
                        label: 'Lampiran ${index + 1}',
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (order.status == 'pending_review' &&
              order.attachmentPaths.length < 5)
            TextButton.icon(
              onPressed: busy ? null : () => _append(order),
              icon: const Icon(Icons.attach_file_rounded),
              label: const Text('Tambah lampiran'),
            ),
          if (order.status == 'quoted')
            FilledButton(
              onPressed: busy ? null : () => _approve(order),
              child: const Text('Setujui penawaran'),
            ),
          if (order.status == 'pending_review' || order.status == 'quoted')
            TextButton(
              onPressed: busy ? null : () => _cancel(order),
              child: const Text('Batalkan custom order'),
            ),
          if (order.orderId case final id?)
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => OrderDetailView(orderId: id)),
              ),
              child: const Text('Lihat pesanan'),
            ),
        ],
      ),
    );
  }
}

class _QuotationView extends StatefulWidget {
  final CustomOrderModel order;
  const _QuotationView({required this.order});

  @override
  State<_QuotationView> createState() => _QuotationViewState();
}

class _QuotationViewState extends State<_QuotationView> {
  int? _addressId;

  Future<void> _selectAddress() async {
    final selected = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressView(
          selectForCheckout: true,
          selectedId:
              _addressId ??
              context.read<AddressController>().primaryAddress?.id,
        ),
      ),
    );
    if (mounted) setState(() => _addressId = selected ?? _addressId);
  }

  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final addresses = context.watch<AddressController>();
    final address =
        addresses.addresses
            .where((item) => item.id == _addressId)
            .firstOrNull ??
        addresses.primaryAddress ??
        addresses.addresses.firstOrNull;
    return Scaffold(
      backgroundColor: HomeStyle.surface,
      appBar: const AddressAppBar(title: 'Detail Pengajuan Custom'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.order.referenceNumber),
          Text(widget.order.statusLabel),
          const Divider(),
          Text(
            'Penawaran dari Admin Mitra',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (widget.order.estimatedPrice case final price?)
            Text('Estimasi harga: ${formatRupiah(price)}'),
          if (widget.order.estimatedTime case final time?)
            Text('Estimasi pengerjaan: $time'),
          if (widget.order.adminNotes case final notes?)
            Text('Catatan admin: $notes'),
          const Divider(),
          Text(
            'Spesifikasi Anda',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(widget.order.description),
          if (widget.order.attachmentPaths.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, path)
                    in widget.order.attachmentPaths.indexed)
                  SizedBox.square(
                    dimension: 78,
                    child: _AttachmentThumbnail(
                      path: path,
                      label: 'Lampiran ${index + 1}',
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          CheckoutPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Alamat Pengiriman untuk Persetujuan',
                  style: HomeStyle.text(15, weight: FontWeight.w700),
                ),
                if (address != null) ...[
                  const SizedBox(height: 8),
                  Text('${address.recipientName} • ${address.phone}'),
                  Text(
                    [
                          address.detail,
                          address.village,
                          address.district,
                          address.city,
                          address.province,
                          address.postalCode,
                        ]
                        .whereType<String>()
                        .where((part) => part.isNotEmpty)
                        .join(', '),
                  ),
                ],
                TextButton(
                  onPressed: _selectAddress,
                  child: Text(
                    address == null ? 'Tambah Alamat' : 'Ganti Alamat',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
          const Text(
            'Harga akhir mencakup ongkir yang dihitung setelah penawaran disetujui.',
          ),
        ],
      ),
      bottomNavigationBar: AddressFooter(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              onPressed: () =>
                  Navigator.pop(context, (addressId: null, notes: '')),
              child: const Text('Batalkan Pengajuan'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: AddressFooter.buttonStyle,
              onPressed: address == null
                  ? null
                  : () => Navigator.pop(context, (
                      addressId: address.id,
                      notes: _notes.text,
                    )),
              child: const Text('Setujui & Lanjut Bayar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentThumbnail extends StatefulWidget {
  const _AttachmentThumbnail({required this.path, required this.label});

  final String path;
  final String label;

  @override
  State<_AttachmentThumbnail> createState() => _AttachmentThumbnailState();
}

class _AttachmentThumbnailState extends State<_AttachmentThumbnail> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _AttachmentThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _load();
  }

  void _load() {
    _bytes = context.read<CustomOrderController>().service.attachment(
      widget.path,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        return Image.memory(
          snapshot.data!,
          fit: BoxFit.cover,
          semanticLabel: widget.label,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        );
      }
      if (snapshot.hasError) {
        return IconButton(
          tooltip: 'Muat ulang ${widget.label}',
          onPressed: () => setState(_load),
          icon: const Icon(Icons.refresh),
        );
      }
      return const Center(
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    },
  );
}
