import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/network/token_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_layout.dart';
import '../../widgets/auth/auth_otp_form.dart';

class VerifyEmailView extends StatefulWidget {
  final String email;

  const VerifyEmailView({super.key, required this.email});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  String? _submitError;
  bool _isSubmitting = false;

  Future<void> _handleVerify(String code) async {
    if (_isSubmitting) return;

    final controller = context.read<AuthController>();
    if (controller.isLoading) return;
    setState(() => _isSubmitting = true);
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    final success = await controller.verifyEmail(widget.email, code);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email berhasil diverifikasi. Silakan login.'),
          backgroundColor: AppTheme.success,
        ),
      );
      // Hapus semua halaman sebelumnya dan arahkan ke login
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      TokenStore.instance.endSession();
    } else {
      setState(
        () => _submitError = controller.errorMessage ?? 'Verifikasi OTP gagal.',
      );
    }
  }

  Future<bool> _handleResend() async {
    final controller = context.read<AuthController>();
    if (_isSubmitting || controller.isLoading) return false;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    final success = await controller.resendOtp(widget.email);

    if (!mounted) return false;
    setState(() => _isSubmitting = false);

    if (!success) {
      setState(
        () => _submitError =
            controller.errorMessage ?? 'Gagal mengirim ulang OTP.',
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSubmitting || context.watch<AuthController>().isLoading;
    return AuthLayout(
      title: 'Verifikasi Email Anda',
      subtitle: 'Masukkan 6 digit kode verifikasi yang telah dikirim ke ',
      email: widget.email,
      badge: 'verify-email',
      footer: TextButton(
        onPressed: busy
            ? null
            : () async {
                await context.read<AuthController>().cancelEmailVerification();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (_) => false,
                );
              },
        style: TextButton.styleFrom(foregroundColor: AuthLayout.muted),
        child: const Text('Ganti alamat email'),
      ),
      child: AuthOtpForm(
        busy: busy,
        error: _submitError,
        submitLabel: 'Verifikasi Sekarang',
        onSubmit: _handleVerify,
        onResend: _handleResend,
      ),
    );
  }
}
