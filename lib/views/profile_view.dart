import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/address_controller.dart';
import '../core/network/token_store.dart';
import 'address_view.dart';
import 'auth/forgot_password_view.dart';
import 'custom_order_view.dart';
import 'edit_profile_view.dart';
import 'refund_history_view.dart';
import '../widgets/home/home_style.dart';
import '../widgets/stitch/stitch_identity.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/stitch/stitch_symbols.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.onOrders});

  final VoidCallback onOrders;

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk membuka pesanan dan alamat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AuthController>().logout();
    if (context.mounted) TokenStore.instance.endSession();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final addresses = context.watch<AddressController?>();
    final addressCount =
        addresses != null &&
            !addresses.isLoading &&
            addresses.errorMessage == null
        ? addresses.addresses.length
        : null;
    final edit = user == null
        ? null
        : () => _open(context, const EditProfileView());
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const StitchBar(title: 'Profil Saya', root: true),
      body: ListView(
        padding: StitchStyle.pagePadding,
        children: [
          StitchIdentity(
            user: user,
            showEmail: true,
            action: IconButton.filled(
              tooltip: 'Ubah profil',
              style: IconButton.styleFrom(
                minimumSize: const Size.square(48),
                backgroundColor: Colors.white,
                foregroundColor: HomeStyle.ink,
              ),
              onPressed: edit,
              icon: const Icon(StitchSymbols.edit, size: 20),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              _shortcut(StitchSymbols.shoppingBag, 'Pesanan', onOrders),
              _shortcut(
                StitchSymbols.autoAwesome,
                'Custom Order',
                () => _open(context, const CustomOrderView()),
              ),
              _shortcut(
                StitchSymbols.replay,
                'Refund',
                () => _open(context, const RefundHistoryView()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: HomeStyle.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _menu(
                  StitchSymbols.manageAccounts,
                  'Ubah Profil & Email',
                  edit,
                  subtitle: 'Mengganti email memerlukan verifikasi OTP ulang',
                ),
                const Divider(height: 1, color: StitchStyle.border),
                _menu(
                  StitchSymbols.locationOn,
                  'Daftar Alamat Pengiriman',
                  () => _open(context, const AddressView()),
                  trailing: addressCount != null
                      ? StitchPill('$addressCount Alamat', color: Colors.white)
                      : null,
                ),
                const Divider(height: 1, color: StitchStyle.border),
                _menu(
                  StitchSymbols.lock,
                  'Ubah Kata Sandi',
                  user == null
                      ? null
                      : () => _open(
                          context,
                          ForgotPasswordView(initialEmail: user.email),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: auth.isLoading ? null : () => _logout(context),
            icon: const Icon(
              StitchSymbols.logout,
              size: 20,
              color: StitchStyle.error,
            ),
            label: const Text('Keluar dari Akun'),
            style: FilledButton.styleFrom(
              backgroundColor: StitchStyle.errorTint,
              foregroundColor: HomeStyle.ink,
              textStyle: StitchStyle.button,
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _shortcut(IconData icon, String label, VoidCallback action) =>
      Expanded(
        child: Material(
          color: HomeStyle.surface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: action,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 4,
                  children: [
                    Icon(icon, size: 24, color: HomeStyle.ink),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: StitchStyle.caption,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _menu(
    IconData icon,
    String title,
    VoidCallback? action, {
    String? subtitle,
    Widget? trailing,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final placeBadgeBelow = MediaQuery.textScalerOf(context).scale(12) > 17;
      return InkWell(
        onTap: action,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 8,
              children: [
                Icon(icon, size: 22, color: HomeStyle.ink),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(title, style: StitchStyle.label),
                      if (subtitle != null)
                        Text(subtitle, style: StitchStyle.muted),
                      if (placeBadgeBelow && trailing != null) trailing,
                    ],
                  ),
                ),
                if (!placeBadgeBelow) ?trailing,
                const Icon(
                  StitchSymbols.chevronRight,
                  size: 20,
                  color: HomeStyle.muted,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
