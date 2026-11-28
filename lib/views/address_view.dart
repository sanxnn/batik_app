import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/address_controller.dart';
import '../models/address_model.dart';
import '../widgets/common/content_state.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/home/home_style.dart';
import 'form_address_view.dart';

enum _AddressAction { edit, primary, remove }

class AddressView extends StatefulWidget {
  const AddressView({
    super.key,
    this.selectForCheckout = false,
    this.selectedId,
  });

  final bool selectForCheckout;
  final int? selectedId;

  @override
  State<AddressView> createState() => _AddressViewState();
}

class _AddressViewState extends State<AddressView> {
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AddressController>().fetchAddresses();
    });
  }

  void _openForm([AddressModel? address]) => Navigator.push(
    context,
    MaterialPageRoute<bool>(builder: (_) => AddressFormView(address: address)),
  );

  Future<void> _action(_AddressAction action, AddressModel address) async {
    if (_mutating) return;
    if (action == _AddressAction.edit) {
      _openForm(address);
      return;
    }
    final removing = action == _AddressAction.remove;
    if (removing) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Hapus alamat?'),
          content: Text('Alamat “${address.label}” akan dihapus dari daftar.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(
                'Hapus',
                style: TextStyle(color: Theme.of(dialog).colorScheme.error),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || _mutating) return;
    }
    setState(() => _mutating = true);
    final controller = context.read<AddressController>();
    final success = removing
        ? await controller.deleteAddress(address.id)
        : await controller.setPrimary(address.id);
    if (!mounted) return;
    setState(() => _mutating = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (removing ? 'Alamat dihapus.' : 'Alamat utama diperbarui.')
              : controller.errorMessage ?? 'Alamat gagal diperbarui.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AddressController>();
    final busy = _mutating || controller.isLoading || controller.isSaving;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AddressAppBar(
        title: widget.selectForCheckout ? 'Pilih Alamat' : 'Daftar Alamat',
        action: TextButton(
          style: TextButton.styleFrom(foregroundColor: HomeStyle.link),
          onPressed: busy ? null : _openForm,
          child: const Text('+ Tambah'),
        ),
      ),
      bottomNavigationBar: AddressFooter(
        child: FilledButton(
          style: AddressFooter.buttonStyle,
          onPressed: busy ? null : _openForm,
          child: const Text('+ Tambah Alamat Baru'),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (!busy) await controller.fetchAddresses();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            if (controller.isLoading || _mutating)
              const LinearProgressIndicator(semanticsLabel: 'Memuat alamat'),
            if (controller.errorMessage case final error?)
              ContentState(
                icon: Icons.sync_problem_rounded,
                message: error,
                onRetry: controller.fetchAddresses,
              )
            else if (controller.addresses.isEmpty && !controller.isLoading)
              const ContentState(
                icon: Icons.location_on_outlined,
                message: 'Belum ada alamat pengiriman.',
              ),
            for (final address in controller.addresses)
              _addressCard(address, busy: busy),
          ],
        ),
      ),
    );
  }

  Widget _addressCard(AddressModel address, {required bool busy}) {
    final highlighted = widget.selectForCheckout
        ? address.id == widget.selectedId
        : address.isPrimary;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlighted ? HomeStyle.peach : HomeStyle.surface,
        borderRadius: BorderRadius.circular(16),
        border: highlighted
            ? Border.all(color: HomeStyle.orange, width: 2)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      address.label,
                      style: HomeStyle.text(15, weight: FontWeight.w600),
                    ),
                    if (address.isPrimary)
                      DecoratedBox(
                        decoration: const ShapeDecoration(
                          color: Colors.white,
                          shape: StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            'Alamat Utama',
                            style: HomeStyle.text(12, color: HomeStyle.link),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit alamat ${address.label}',
                onPressed: busy
                    ? null
                    : () => _action(_AddressAction.edit, address),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Hapus alamat ${address.label}',
                onPressed: busy
                    ? null
                    : () => _action(_AddressAction.remove, address),
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
          Text(
            '${address.recipientName} • ${address.phone}',
            style: HomeStyle.text(14),
          ),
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
                .where((part) => part.trim().isNotEmpty)
                .join(', '),
            style: HomeStyle.text(13, color: HomeStyle.muted),
          ),
          if (widget.selectForCheckout)
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context, address.id),
              style: TextButton.styleFrom(foregroundColor: HomeStyle.link),
              child: const Text('Pilih alamat ini'),
            )
          else if (!address.isPrimary)
            TextButton(
              onPressed: busy
                  ? null
                  : () => _action(_AddressAction.primary, address),
              style: TextButton.styleFrom(foregroundColor: HomeStyle.link),
              child: const Text('Jadikan Alamat Utama'),
            ),
        ],
      ),
    );
  }
}
