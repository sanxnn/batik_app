import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../widgets/auth/auth_layout.dart';
import '../../widgets/auth/auth_otp_form.dart';

class ResetPasswordOtpView extends StatefulWidget {
  final String email;

  const ResetPasswordOtpView({super.key, required this.email});

  @override
  State<ResetPasswordOtpView> createState() => _ResetPasswordOtpViewState();
}

class _ResetPasswordOtpViewState extends State<ResetPasswordOtpView> {
  String? _submitError;
  bool _isSubmitting = false;

  Future<void> _handleVerify(String code) async {
    if (_isSubmitting) return;

    final controller = context.read<AuthController>();
    if (controller.isLoading) return;
    setState(() => _isSubmitting = true);
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    final resetToken = await controller.verifyPasswordResetOtp(
      widget.email,
      code,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (resetToken != null) {
      Navigator.pushReplacementNamed(
        context,
        '/reset-password',
        arguments: {'email': widget.email, 'resetToken': resetToken},
      );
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
    final success = await controller.forgotPassword(widget.email);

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

  void _back() => Navigator.maybePop(context);

  @override
  Widget build(BuildContext context) {
    final busy = _isSubmitting || context.watch<AuthController>().isLoading;
    return AuthLayout(
      title: 'Verifikasi Kode Reset',
      subtitle: 'Masukkan 6 digit kode OTP yang dikirim ke ',
      email: widget.email,
      subtitleSuffix: ' sebelum membuat kata sandi baru.',
      badge: 'reset-otp',
      onBack: busy ? null : _back,
      footer: TextButton(
        onPressed: busy ? null : _back,
        style: TextButton.styleFrom(foregroundColor: AuthLayout.muted),
        child: const Text('Kembali ke Lupa Kata Sandi'),
      ),
      child: AuthOtpForm(
        busy: busy,
        error: _submitError,
        submitLabel: 'Verifikasi & Lanjut',
        onSubmit: _handleVerify,
        onResend: _handleResend,
      ),
    );
  }
}
