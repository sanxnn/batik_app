import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../core/network/token_store.dart';
import 'address_view.dart';
import 'auth/forgot_password_view.dart';
import 'custom_order_view.dart';
import 'edit_profile_view.dart';
import 'refund_history_view.dart';
import '../widgets/home/home_style.dart';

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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = user?.name ?? 'Akun pelanggan';
    return Scaffold(
      backgroundColor: HomeStyle.surface,
      appBar: AppBar(
        title: const Text('Profil Saya'),
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Card.outlined(
            color: Colors.white,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: HomeStyle.peach,
                    foregroundColor: HomeStyle.link,
                    child: Text(user?.initials ?? 'AP'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  if (user != null)
                    Text(user.email, textAlign: TextAlign.center),
                  if (user?.isEmailVerified == true) ...[
                    const SizedBox(height: 8),
                    const Chip(
                      avatar: Icon(Icons.check_circle_outline, size: 18),
                      label: Text('Terverifikasi'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              ActionChip(
                avatar: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Pesanan'),
                onPressed: onOrders,
              ),
              ActionChip(
                avatar: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Custom Order'),
                onPressed: () => _open(context, const CustomOrderView()),
              ),
              ActionChip(
                avatar: const Icon(Icons.replay),
                label: const Text('Refund'),
                onPressed: () => _open(context, const RefundHistoryView()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card.outlined(
            color: Colors.white,
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _link(
                  context,
                  Icons.manage_accounts_outlined,
                  'Ubah Profil & Email',
                  const EditProfileView(),
                  subtitle: 'Mengganti email memerlukan verifikasi OTP ulang',
                  enabled: user != null,
                ),
                const Divider(height: 1),
                _link(
                  context,
                  Icons.location_on_outlined,
                  'Daftar Alamat Pengiriman',
                  const AddressView(),
                ),
                const Divider(height: 1),
                _link(
                  context,
                  Icons.lock_outline,
                  'Ubah Kata Sandi',
                  ForgotPasswordView(initialEmail: user?.email ?? ''),
                  enabled: user != null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: auth.isLoading ? null : () => _logout(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar dari Akun'),
            style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _link(
    BuildContext context,
    IconData icon,
    String title,
    Widget page, {
    bool enabled = true,
    String? subtitle,
  }) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right_rounded),
    subtitle: subtitle == null ? null : Text(subtitle),
    onTap: enabled ? () => _open(context, page) : null,
  );
}
