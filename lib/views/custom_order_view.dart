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
import '../widgets/home/home_style.dart';
import '../widgets/common/form_error.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/stitch/stitch_symbols.dart';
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
  final _previews = <XFile, Uint8List>{};
  int? _expandedOrder;
  bool _pickingFiles = false;
  bool _preparingReferences = false;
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

  Future<bool> _cancel(CustomOrderModel order) async {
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
    if (!mounted || confirmed != true) return false;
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
    return success;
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
      _previews.clear();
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
      final addressId = await Navigator.push<int>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              _QuotationView(order: order, onCancel: () => _cancel(order)),
        ),
      );
      if (!mounted || addressId == null) return;
      final controller = context.read<CustomOrderController>();
      final orderId = await controller.approve(order.id, addressId: addressId);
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

  Future<void> _addReferences() async {
    if (_preparingReferences) return;
    setState(() => _preparingReferences = true);
    try {
      final files = await _pickFiles(5 - _attachments.length);
      final images = await Future.wait(
        files.map((file) async => MapEntry(file, await file.readAsBytes())),
      );
      if (!mounted || images.isEmpty) return;
      setState(() {
        _previews.addEntries(images);
        _attachments.addAll(files);
      });
    } catch (_) {
      if (mounted) _message('Foto tidak dapat dibuka.', error: true);
    } finally {
      if (mounted) setState(() => _preparingReferences = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CustomOrderController>();
    final busy =
        controller.isSaving ||
        _pickingFiles ||
        _preparingQuote ||
        _preparingReferences;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const StitchBar(title: 'Pesanan Custom Batik'),
      body: RefreshIndicator(
        onRefresh: () => controller.load(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: StitchStyle.pagePadding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            StitchPanel(
              radius: 999,
              padding: const EdgeInsets.all(4),
              child: Row(
                spacing: 4,
                children: [
                  _tab('Ajukan Custom', false, busy),
                  _tab(
                    controller.canLoadMore || controller.orders.isEmpty
                        ? 'Riwayat'
                        : 'Riwayat (${controller.orders.length})',
                    true,
                    busy,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (!_showHistory)
              _form(busy, controller.isSaving)
            else ...[
              if (controller.isLoading)
                const LinearProgressIndicator(
                  semanticsLabel: 'Memuat custom order',
                )
              else if (controller.orders.isEmpty)
                ContentState(
                  icon: StitchSymbols.autoAwesome,
                  message: controller.errorMessage ?? 'Belum ada custom order.',
                  onRetry: controller.errorMessage == null
                      ? null
                      : () => controller.load(refresh: true),
                ),
              for (final order in controller.orders) ...[
                _requestCard(context, order, busy),
                const SizedBox(height: 16),
              ],
              if (controller.canLoadMore)
                TextButton(
                  onPressed: () => controller.load(),
                  child: const Text('Muat lainnya'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool history, bool busy) => Expanded(
    child: Semantics(
      selected: history == _showHistory,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          backgroundColor: history == _showHistory
              ? Colors.white
              : Colors.transparent,
          foregroundColor: history == _showHistory
              ? HomeStyle.ink
              : HomeStyle.muted,
          textStyle: StitchStyle.label,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          shape: const StadiumBorder(),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: busy ? null : () => setState(() => _showHistory = history),
        child: Text(label, textAlign: TextAlign.center),
      ),
    ),
  );

  Widget _form(bool busy, bool saving) => Form(
    key: _requestForm,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            ValueListenableBuilder(
              valueListenable: _description,
              builder: (_, value, _) => Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      'Deskripsi & Spesifikasi Batik',
                      style: StitchStyle.label,
                    ),
                  ),
                  Text(
                    '${value.text.characters.length} / 1000',
                    style: StitchStyle.caption.copyWith(color: HomeStyle.muted),
                  ),
                ],
              ),
            ),
            Semantics(
              label: 'Deskripsi & Spesifikasi Batik',
              child: TextFormField(
                controller: _description,
                enabled: !busy,
                maxLength: 1000,
                minLines: 5,
                maxLines: 5,
                style: StitchStyle.body,
                validator: (value) => (value?.trim().runes.length ?? 0) < 10
                    ? 'Isi minimal 10 karakter.'
                    : null,
                decoration: StitchStyle.input(
                  'Jelaskan motif, jenis kain, ukuran, jumlah, dan detail kebutuhan Anda (min. 10 karakter)...',
                  multiline: true,
                ),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              'Gambar Referensi (Opsional, Maks. 5 Foto)',
              style: StitchStyle.label,
            ),
            StitchDashedBorder(
              child: TextButton(
                onPressed: busy || _attachments.length >= 5
                    ? null
                    : _addReferences,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 84),
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    const Icon(
                      StitchSymbols.addPhotoAlternate,
                      size: 22,
                      color: HomeStyle.link,
                    ),
                    Flexible(
                      child: Text(
                        '+ Tambah Foto • JPEG/PNG/WebP maks. 2MB',
                        textAlign: TextAlign.center,
                        style: StitchStyle.caption.copyWith(
                          color: HomeStyle.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_attachments.isNotEmpty)
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final file in _attachments)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox.square(
                        dimension: 84,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              _previews[file]!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(StitchSymbols.image),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton(
                                tooltip: 'Hapus ${file.name}',
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                        _attachments.remove(file);
                                        _previews.remove(file);
                                      }),
                                icon: const CircleAvatar(
                                  radius: 14,
                                  backgroundColor: HomeStyle.charcoal,
                                  child: Icon(
                                    StitchSymbols.close,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (_submitError case final message?) FormError(message),
        AuthButton(
          text: 'Kirim Pengajuan Custom',
          style: StitchStyle.primary(),
          onPressed: busy ? null : _create,
          isLoading: saving,
        ),
      ],
    ),
  );

  Widget _requestCard(BuildContext context, CustomOrderModel order, bool busy) {
    final quote = order.status == 'quoted';
    final expanded = _expandedOrder == order.id;
    final color = switch (order.status) {
      'quoted' => StitchStyle.warningTint,
      'approved' => StitchStyle.successTint,
      'rejected' || 'cancelled' => StitchStyle.errorTint,
      _ => StitchStyle.infoTint,
    };
    return Material(
      color: HomeStyle.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy
            ? null
            : quote
            ? () => _approve(order)
            : () => setState(() => _expandedOrder = expanded ? null : order.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      order.referenceNumber,
                      style: StitchStyle.caption.copyWith(
                        color: HomeStyle.muted,
                      ),
                    ),
                  ),
                  Flexible(
                    child: StitchPill(switch (order.status) {
                      'quoted' => 'Penawaran Dikirim',
                      'pending_review' => 'Menunggu Review',
                      _ => order.statusLabel,
                    }, color: color),
                  ),
                ],
              ),
              Text(order.description, style: StitchStyle.small),
              if (quote) ...[
                const Divider(height: 1, color: StitchStyle.border),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        order.estimatedPrice == null
                            ? ''
                            : _rupiah(order.estimatedPrice!),
                        style: StitchStyle.h2,
                      ),
                    ),
                    Flexible(
                      child: FilledButton(
                        style:
                            StitchStyle.primary(textStyle: StitchStyle.caption)
                                .copyWith(
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, 48),
                                  ),
                                ),
                        onPressed: busy ? null : () => _approve(order),
                        child: const Text('Setujui & Bayar'),
                      ),
                    ),
                  ],
                ),
              ],
              if (expanded) ...[
                if (order.estimatedTime case final time?)
                  Text('Estimasi: $time', style: StitchStyle.small),
                if (order.adminNotes case final notes?)
                  Text('Catatan admin: $notes', style: StitchStyle.small),
                if (order.attachmentPaths.isNotEmpty) _referenceImages(order),
                if (order.status == 'pending_review' &&
                    order.attachmentPaths.length < 5)
                  TextButton(
                    onPressed: busy ? null : () => _append(order),
                    child: const Text('Tambah lampiran'),
                  ),
                if (order.status == 'pending_review')
                  TextButton(
                    onPressed: busy ? null : () => _cancel(order),
                    child: const Text('Batalkan Pengajuan'),
                  ),
                if (order.orderId case final id?)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderDetailView(orderId: id),
                      ),
                    ),
                    child: const Text('Lihat pesanan'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _rupiah(int amount) => formatRupiah(amount).replaceFirst('Rp ', 'Rp');

Widget _referenceImages(CustomOrderModel order) => Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    for (final (index, path) in order.attachmentPaths.indexed)
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(
          dimension: 64,
          child: _AttachmentThumbnail(
            path: path,
            label: 'Lampiran ${index + 1}',
          ),
        ),
      ),
  ],
);

class _QuotationView extends StatefulWidget {
  final CustomOrderModel order;
  final Future<bool> Function() onCancel;
  const _QuotationView({required this.order, required this.onCancel});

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

  bool _cancelling = false;

  Future<void> _cancel() async {
    setState(() => _cancelling = true);
    try {
      final cancelled = await widget.onCancel();
      if (mounted && cancelled) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final addresses = context.watch<AddressController>();
    final order = widget.order;
    final address =
        addresses.addresses
            .where((item) => item.id == _addressId)
            .firstOrNull ??
        addresses.primaryAddress ??
        addresses.addresses.firstOrNull;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const StitchBar(title: 'Detail Pengajuan Custom'),
      body: ListView(
        padding: StitchStyle.pagePadding,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const StitchPill(
                'Menunggu Persetujuan Anda',
                color: StitchStyle.warningTint,
              ),
              Text(
                order.referenceNumber,
                style: StitchStyle.caption.copyWith(color: HomeStyle.muted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          StitchPanel(
            radius: 16,
            color: HomeStyle.peach,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text('Penawaran dari Admin Mitra', style: StitchStyle.h1),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Expanded(
                      child: _metric(
                        'Estimasi Harga',
                        order.estimatedPrice == null
                            ? '—'
                            : _rupiah(order.estimatedPrice!),
                        color: HomeStyle.link,
                      ),
                    ),
                    Expanded(
                      child: _metric(
                        'Estimasi Pengerjaan',
                        order.estimatedTime ?? '—',
                      ),
                    ),
                  ],
                ),
                if (order.adminNotes case final notes?)
                  StitchPanel(
                    color: Colors.white,
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          'Catatan Admin',
                          style: StitchStyle.caption.copyWith(
                            color: HomeStyle.muted,
                          ),
                        ),
                        Text(notes, style: StitchStyle.small),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StitchPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text('Spesifikasi & Lampiran Anda', style: StitchStyle.h2),
                Text(order.description, style: StitchStyle.muted),
                if (order.attachmentPaths.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _referenceImages(order),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StitchPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  'Pilih Alamat Pengiriman untuk Persetujuan',
                  style: StitchStyle.label,
                ),
                StitchPanel(
                  color: Colors.white,
                  outlined: true,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Text(
                              address == null
                                  ? 'Belum ada alamat'
                                  : '${address.recipientName} • ${address.phone}',
                              style: StitchStyle.label,
                            ),
                          ),
                          Flexible(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: HomeStyle.link,
                                  textStyle: StitchStyle.caption,
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                ),
                                onPressed: _cancelling ? null : _selectAddress,
                                child: Text(
                                  address == null
                                      ? 'Tambah Alamat'
                                      : 'Ganti Alamat',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (address != null)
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
                          style: StitchStyle.muted,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: AddressFooter(
        child: Row(
          spacing: 8,
          children: [
            if (MediaQuery.sizeOf(context).width >= 360 &&
                MediaQuery.textScalerOf(context).scale(13) <= 16)
              _cancelButton()
            else
              Expanded(child: _cancelButton()),
            Expanded(
              child: FilledButton(
                style: StitchStyle.primary(textStyle: StitchStyle.label),
                onPressed: _cancelling || address == null
                    ? null
                    : () => Navigator.pop(context, address.id),
                child: const Text(
                  'Setujui & Lanjut Bayar',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cancelButton() => OutlinedButton(
    style: StitchStyle.outline(destructive: true),
    onPressed: _cancelling ? null : _cancel,
    child: const Text('Batalkan Pengajuan', textAlign: TextAlign.center),
  );

  Widget _metric(String label, String value, {Color color = HomeStyle.ink}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(label, style: StitchStyle.muted),
          Text(value, style: StitchStyle.h1.copyWith(color: color)),
        ],
      );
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
