import 'package:batik_app/widgets/auth/auth_button.dart';
import 'package:batik_app/widgets/auth/auth_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../widgets/common/form_error.dart';
import '../../widgets/auth/auth_layout.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;
  String? _submitError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final controller = context.read<AuthController>();
    if (controller.isLoading || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    final outcome = await controller.login(
      _emailCtrl.text.trim(),
      _passwordCtrl.text,
    );

    if (!mounted) return;

    switch (outcome) {
      case LoginOutcome.authenticated:
        Navigator.pushReplacementNamed(context, '/home');
      case LoginOutcome.needsVerification:
        Navigator.pushNamed(
          context,
          '/verify-email',
          arguments: controller.pendingVerificationEmail,
        );
      case LoginOutcome.failed:
        setState(() => _submitError = controller.errorMessage ?? 'Login gagal');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthController>().isLoading;
    return AuthLayout(
      title: 'Selamat Datang Kembali',
      subtitle: 'Masuk ke akun Anda untuk melanjutkan belanja batik dan memantau pesanan.',
      onBack: Navigator.canPop(context)
          ? () => Navigator.maybePop(context)
          : null,
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Belum punya akun?', style: AuthLayout.helper),
          TextButton(
            onPressed: isLoading
                ? null
                : () => Navigator.pushNamed(context, '/register'),
            child: const Text('Daftar Sekarang'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_submitError case final message?) FormError(message),
            AuthTextField(
              controller: _emailCtrl,
              label: 'Email',
              hint: 'nama@email.com',
              prefixIcon: const _LoginIcon('email'),
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !isLoading,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email wajib diisi';
                }
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                    .hasMatch(value.trim())) {
                  return 'Format email tidak valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _passwordCtrl,
              label: 'Kata Sandi',
              hint: 'Masukkan kata sandi',
              prefixIcon: const _LoginIcon('lock'),
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !isLoading,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              suffixIcon: AuthLayout.visibility(
                _obscurePassword,
                () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Kata sandi wajib diisi'
                  : null,
              onSubmitted: (_) => _handleLogin(),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: isLoading
                    ? null
                    : () => Navigator.pushNamed(context, '/forgot-password'),
                child: const Text('Lupa Kata Sandi?'),
              ),
            ),
            const SizedBox(height: 20),
            AuthButton(
              text: 'Masuk',
              isLoading: isLoading,
              onPressed: _handleLogin,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginIcon extends StatelessWidget {
  const _LoginIcon(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 16),
      child: AuthLayout.asset(name),
    ),
  );
}
