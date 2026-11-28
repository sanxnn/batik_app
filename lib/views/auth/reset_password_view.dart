import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/network/token_store.dart';
import '../../widgets/common/form_error.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_layout.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_button.dart';

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _submitError;
  bool _isSubmitting = false;
  bool _hidePassword = true;
  bool _hideConfirmation = true;

  String? _email;
  String? _resetToken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      _email = args['email'] as String?;
      _resetToken = args['resetToken'] as String?;
    }

    if (_email == null || _resetToken == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/forgot-password');
        }
      });
    }
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    if (!_formKey.currentState!.validate() || _isSubmitting) return;
    if (_email == null || _resetToken == null) return;

    final controller = context.read<AuthController>();
    if (controller.isLoading) return;
    setState(() => _isSubmitting = true);
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    final success = await controller.resetPassword(
      email: _email!,
      resetToken: _resetToken!,
      password: _passwordCtrl.text,
      passwordConfirmation: _confirmPasswordCtrl.text,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diubah. Silakan login kembali.'),
          backgroundColor: AppTheme.success,
        ),
      );
      // Hapus semua halaman dan arahkan ke login
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      TokenStore.instance.endSession();
    } else {
      setState(
        () => _submitError =
            controller.errorMessage ?? 'Gagal mengubah password.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, controller, _) {
        return AuthLayout(
          title: 'Buat Kata Sandi Baru',
          subtitle:
              'Masukkan kata sandi baru untuk mengamankan kembali akun Anda.',
          onBack: _isSubmitting || controller.isLoading
              ? null
              : () => Navigator.maybePop(context),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_submitError case final message?) FormError(message),
                AuthTextField(
                  controller: _passwordCtrl,
                  label: 'Kata Sandi Baru',
                  hint: 'Buat kata sandi baru',
                  helperText: 'Minimal 8 karakter',
                  labelStyle: AuthLayout.label,
                  inputStyle: AuthLayout.input,
                  autofillHints: const [AutofillHints.newPassword],
                  obscureText: _hidePassword,
                  suffixIcon: AuthLayout.visibility(
                    _hidePassword,
                    () => setState(() => _hidePassword = !_hidePassword),
                  ),
                  enabled: !_isSubmitting && !controller.isLoading,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.length < 8) {
                      return 'Password minimal 8 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _confirmPasswordCtrl,
                  label: 'Konfirmasi Kata Sandi Baru',
                  hint: 'Ulangi kata sandi baru',
                  labelStyle: AuthLayout.label,
                  inputStyle: AuthLayout.input,
                  obscureText: _hideConfirmation,
                  suffixIcon: AuthLayout.visibility(
                    _hideConfirmation,
                    () =>
                        setState(() => _hideConfirmation = !_hideConfirmation),
                  ),
                  enabled: !_isSubmitting && !controller.isLoading,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _handleReset(),
                  validator: (value) {
                    if (value != _passwordCtrl.text) {
                      return 'Password tidak cocok';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                AuthButton(
                  text: 'Simpan Kata Sandi Baru',
                  isLoading: _isSubmitting || controller.isLoading,
                  onPressed: _handleReset,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
