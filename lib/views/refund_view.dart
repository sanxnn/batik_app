import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../core/utils/api_error.dart';
import '../core/utils/image_files.dart';
import '../models/order_model.dart';
import '../models/refund_model.dart';
import '../services/refund_service.dart';
import '../widgets/auth/auth_button.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/common/form_error.dart';
import '../widgets/home/home_style.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/stitch/stitch_symbols.dart';

class RefundView extends StatefulWidget {
  final int? orderId;
  final int? refundId;
  final OrderModel? order;

  const RefundView({super.key, this.orderId, this.refundId, this.order})
    : assert((orderId == null) != (refundId == null));

  @override
  State<RefundView> createState() => _RefundViewState();
}

class _RefundViewState extends State<RefundView> {
  final _service = RefundService();
  final _reason = TextEditingController();
  RefundModel? _refund;
  XFile? _image;
  Uint8List? _imageBytes;
  Future<Uint8List>? _evidence;
  String? _error;
  bool _busy = false;
  bool _picking = false;
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final id = widget.refundId;
    if (id != null) _run(() => _service.detail(id));
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _run(Future<RefundModel> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final refund = await action();
      if (mounted)
        setState(() {
          if (_refund?.id != refund.id)
            _evidence = _service.evidence(refund.id);
          _refund = refund;
        });
    } catch (error) {
      if (mounted) setState(() => _error = apiErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickImage() async {
    setState(() => _picking = true);
    try {
      final file = await openFile(acceptedTypeGroups: [commerceImages]);
      if (file == null || !mounted) return;
      final valid = await isSupportedImage(file, 5 * 1024 * 1024);
      final bytes = valid ? await file.readAsBytes() : null;
      if (!mounted) return;
      setState(() {
        if (bytes != null) {
          _image = file;
          _imageBytes = bytes;
        }
        _error = valid
            ? null
            : 'Pilih foto JPEG, PNG, atau WebP maksimal 5 MB.';
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Foto tidak dapat dibuka.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _showEvidence(int id) async {
    final image = _service.evidence(id);
    setState(() => _evidence = image);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Foto bukti'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
        content: FutureBuilder(
          future: image,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(apiErrorMessage(snapshot.error!));
            }
            if (!snapshot.hasData) {
              return const Center(
                widthFactor: 1,
                heightFactor: 1,
                child: CircularProgressIndicator(),
              );
            }
            return Image.memory(
              snapshot.data!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Text('Foto tidak dapat ditampilkan.'),
            );
          },
        ),
      ),
    );
  }

  Future<void> _cancel(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan pengajuan refund?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan pengajuan'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _run(() => _service.cancel(id));
  }

  Future<void> _submit() async {
    if (_busy || _picking || !_form.currentState!.validate()) return;
    final image = _image;
    if (image == null) {
      setState(() => _error = 'Pilih satu foto bukti.');
      return;
    }
    FocusScope.of(context).unfocus();
    await _run(
      () => _service.submit(widget.orderId!, _reason.text.trim(), image),
    );
  }

  @override
  Widget build(BuildContext context) {
    final refund = _refund;
    final id = refund?.id ?? widget.refundId;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: StitchBar(
        title: id == null
            ? 'Ajukan Pengembalian Dana'
            : 'Detail Pengajuan Refund',
      ),
      bottomNavigationBar: id == null
          ? AddressFooter(
              child: AuthButton(
                text: 'Kirim Pengajuan Refund',
                style: StitchStyle.primary(),
                onPressed: _picking ? null : _submit,
                isLoading: _busy,
              ),
            )
          : refund?.status == 'pending'
          ? AddressFooter(
              child: OutlinedButton(
                style: StitchStyle.outline(destructive: true).copyWith(
                  textStyle: WidgetStatePropertyAll(StitchStyle.button),
                ),
                onPressed: _busy ? null : () => _cancel(refund!.id),
                child: const Text('Batalkan Pengajuan Refund'),
              ),
            )
          : null,
      body: Form(
        key: _form,
        child: RefreshIndicator(
          onRefresh: () async {
            if (id != null) await _run(() => _service.detail(id));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: StitchStyle.pagePadding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (_busy && id != null) const LinearProgressIndicator(),
              if (refund != null)
                ..._detail(refund)
              else if (id == null)
                ..._submission(),
              if (_error case final message?) ...[
                const SizedBox(height: 16),
                FormError(message),
              ],
              if (refund == null && id != null && _error != null)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() => _service.detail(id)),
                  child: const Text('Coba lagi'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _submission() {
    final order = widget.order;
    final image = _image;
    final bytes = _imageBytes;
    return [
      if (order != null) ...[
        StitchPanel(
          radius: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text('Pesanan #${order.number}', style: StitchStyle.label),
              if (order.paidAmount case final amount?) ...[
                const Divider(height: 1, color: StitchStyle.border),
                LayoutBuilder(
                  builder: (context, _) {
                    final label = Text(
                      'Nominal Pengembalian (Sesuai Pembayaran)',
                      style: StitchStyle.muted,
                    );
                    final value = Text(
                      _rupiah(amount),
                      textAlign: TextAlign.end,
                      style: StitchStyle.h1.copyWith(color: HomeStyle.link),
                    );
                    final scalable =
                        MediaQuery.textScalerOf(context).scale(18) > 22;
                    return scalable
                        ? Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8,
                            runSpacing: 4,
                            children: [label, value],
                          )
                        : Row(
                            spacing: 8,
                            children: [
                              Expanded(child: label),
                              value,
                            ],
                          );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
      ValueListenableBuilder(
        valueListenable: _reason,
        builder: (context, value, _) => Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text('Alasan Pengajuan Refund', style: StitchStyle.label),
            ),
            Expanded(
              child: Text(
                '${value.text.characters.length} / 2000 karakter',
                textAlign: TextAlign.end,
                style: StitchStyle.caption.copyWith(color: HomeStyle.muted),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Semantics(
        label: 'Alasan Pengajuan Refund',
        child: TextFormField(
          controller: _reason,
          enabled: !_busy,
          maxLength: 2000,
          minLines: 4,
          maxLines: 4,
          style: StitchStyle.body,
          decoration: StitchStyle.input(
            'Jelaskan kendala pesanan secara rinci (20 - 2.000 karakter)...',
            multiline: true,
          ),
          validator: (value) => (value?.trim().runes.length ?? 0) < 20
              ? 'Isi minimal 20 karakter.'
              : null,
        ),
      ),
      const SizedBox(height: 24),
      Text('Foto Bukti Pendukung (Wajib • 1 File)', style: StitchStyle.label),
      const SizedBox(height: 8),
      StitchDashedBorder(
        child: StitchPanel(
          child: Row(
            spacing: 16,
            children: [
              if (image != null && bytes != null) ...[
                _photo(bytes, size: 56),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        image.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StitchStyle.label,
                      ),
                      Text(
                        '${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB',
                        style: StitchStyle.muted,
                      ),
                    ],
                  ),
                ),
              ] else
                const Expanded(
                  child: Icon(
                    StitchSymbols.addPhotoAlternate,
                    size: 22,
                    color: HomeStyle.link,
                  ),
                ),
              OutlinedButton(
                style: StitchStyle.outline(),
                onPressed: _busy || _picking ? null : _pickImage,
                child: Text(image == null ? 'Pilih Foto' : 'Ganti Foto'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Format JPEG, PNG, atau WebP maksimal 5 MB',
        style: StitchStyle.muted,
      ),
    ];
  }

  List<Widget> _detail(RefundModel refund) => [
    StitchPanel(
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text('Refund #${refund.id}', style: StitchStyle.label),
              StitchPill(
                refund.statusLabel,
                color: switch (refund.status) {
                  'completed' => StitchStyle.successTint,
                  'cancelled' || 'rejected' => StitchStyle.errorTint,
                  'approved' || 'processing' => StitchStyle.infoTint,
                  _ => StitchStyle.warningTint,
                },
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              const Divider(height: 1, color: StitchStyle.border),
              Text(_rupiah(refund.amount), style: StitchStyle.display),
              Text(
                'Jalur Pengembalian: ${refund.method == null ? 'Midtrans / Manual Mitra' : _methodLabel(refund.method!)}',
                style: StitchStyle.muted,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              const Divider(height: 1, color: StitchStyle.border),
              _RefundTimeline(status: refund.status),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    StitchPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text('Alasan Pelanggan', style: StitchStyle.label),
              if (refund.reason case final reason?)
                Text(reason, style: StitchStyle.muted),
            ],
          ),
          if (refund.adminNotes != null || refund.manualReference != null)
            StitchPanel(
              color: Colors.white,
              outlined: true,
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    'Catatan Admin',
                    style: StitchStyle.caption.copyWith(color: HomeStyle.muted),
                  ),
                  if (refund.adminNotes case final notes?)
                    Text(notes, style: StitchStyle.small),
                  if (refund.manualReference case final reference?)
                    Text('Referensi: $reference', style: StitchStyle.small),
                ],
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text('Foto Bukti', style: StitchStyle.label),
              Row(
                spacing: 16,
                children: [
                  Semantics(
                    button: true,
                    label: 'Perbesar foto bukti',
                    child: InkWell(
                      onTap: () => _showEvidence(refund.id),
                      child: FutureBuilder<Uint8List>(
                        future: _evidence,
                        builder: (_, snapshot) => Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            _photo(snapshot.data, size: 80),
                            const Padding(
                              padding: EdgeInsets.all(4),
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Color(0xCC1F242B),
                                child: Icon(
                                  StitchSymbols.zoomIn,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Ketuk untuk memperbesar',
                      style: StitchStyle.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  ];

  Widget _photo(Uint8List? bytes, {required double size}) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox.square(
      dimension: size,
      child: bytes == null
          ? const ColoredBox(
              color: StitchStyle.variant,
              child: Icon(StitchSymbols.image, color: HomeStyle.muted),
            )
          : Image.memory(
              bytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: StitchStyle.variant,
                child: Icon(StitchSymbols.image),
              ),
            ),
    ),
  );

  String _rupiah(int value) => formatRupiah(value).replaceFirst('Rp ', 'Rp');
  String _methodLabel(String method) => switch (method) {
    'midtrans' => 'Midtrans',
    'manual' => 'Manual Mitra',
    _ => method,
  };
}

class _RefundTimeline extends StatelessWidget {
  const _RefundTimeline({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final review = status == 'pending';
    final completed = status == 'completed';
    final active = status == 'approved' || status == 'processing';
    final steps = [
      (
        StitchSymbols.checkCircle,
        'Pengajuan diterima sistem',
        StitchStyle.success,
        true,
      ),
      if (review)
        (
          StitchSymbols.schedule,
          'Menunggu peninjauan admin',
          StitchStyle.warning,
          true,
        ),
      if (active || completed)
        (
          StitchSymbols.checkCircle,
          'Pengajuan disetujui',
          StitchStyle.success,
          true,
        ),
      if (status == 'rejected')
        (StitchSymbols.cancel, 'Pengajuan ditolak', StitchStyle.error, true),
      if (status == 'cancelled')
        (StitchSymbols.cancel, 'Pengajuan dibatalkan', StitchStyle.error, true),
      if (review || active || completed)
        (
          completed
              ? StitchSymbols.checkCircle
              : active
              ? StitchSymbols.schedule
              : StitchSymbols.radioButtonUnchecked,
          completed ? 'Dana dikembalikan' : 'Proses pengembalian dana',
          completed
              ? StitchStyle.success
              : active
              ? StitchStyle.warning
              : HomeStyle.muted,
          active || completed,
        ),
    ];
    return Column(
      spacing: 4,
      children: [
        for (final (icon, label, color, filled) in steps)
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 18, color: color, fill: filled ? 1 : 0),
              Expanded(
                child: Text(
                  label,
                  style: !filled ? StitchStyle.muted : StitchStyle.small,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
