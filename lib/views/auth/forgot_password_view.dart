import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../widgets/common/form_error.dart';
import '../../widgets/auth/auth_layout.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_button.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  late final _emailCtrl = TextEditingController(text: widget.initialEmail);
  final _formKey = GlobalKey<FormState>();
  String? _submitError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleForgot() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<AuthController>();
    if (controller.isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);
    final email = _emailCtrl.text.trim();

    final success = await controller.forgotPassword(email);

    if (!mounted) return;

    if (success) {
      Navigator.pushNamed(context, '/reset-password-otp', arguments: email);
    } else {
      setState(
        () => _submitError = controller.errorMessage ?? 'Gagal mengirim OTP.',
      );
    }
  }

  void _backToLogin() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, controller, _) {
        return AuthLayout(
          title: 'Lupa Kata Sandi?',
          subtitle: 'Masukkan email terdaftar Anda. Kami akan mengirimkan kode verifikasi untuk mengatur ulang kata sandi.',
          badge: 'forgot-password',
          onBack: controller.isLoading ? null : _backToLogin,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_submitError case final message?) FormError(message),
                AuthTextField(
                  controller: _emailCtrl,
                  label: 'Alamat Email',
                  labelStyle: AuthLayout.label,
                  inputStyle: AuthLayout.input,
                  hint: 'nama@email.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  enabled: !controller.isLoading,
                  onSubmitted: (_) {
                    if (!controller.isLoading) _handleForgot();
                  },
                  validator: (value) {
                    final email = value?.trim() ?? '';

                    if (email.isEmpty) {
                      return 'Email wajib diisi';
                    }

                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(email)) {
                      return 'Format email tidak valid';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 24),

                AuthButton(
                  text: 'Kirim Kode Verifikasi',
                  isLoading: controller.isLoading,
                  onPressed: _handleForgot,
                ),

                const SizedBox(height: 8),

                Center(
                  child: TextButton(
                    onPressed: controller.isLoading ? null : _backToLogin,
                    style: TextButton.styleFrom(
                      foregroundColor: AuthLayout.muted,
                    ),
                    child: const Text('Kembali ke Halaman Masuk'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
