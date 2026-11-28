import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../widgets/common/form_error.dart';
import '../../widgets/auth/birth_date_field.dart';
import '../../widgets/auth/auth_layout.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_button.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  String? _submitError;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  String? _gender;
  DateTime? _birthDate;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = context.read<AuthController>();
    if (controller.isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    final success = await controller.register(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      passwordConfirmation: _confirmPasswordCtrl.text,
      gender: _gender!,
      birthDate: _birthDate!,
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      Navigator.pushReplacementNamed(
        context,
        '/verify-email',
        arguments: controller.pendingVerificationEmail,
      );
    } else {
      setState(
        () => _submitError = controller.errorMessage ?? 'Registrasi gagal',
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
    final busy = context.watch<AuthController>().isLoading;
    final today = DateUtils.dateOnly(DateTime.now());
    return AuthLayout(
      title: 'Buat Akun Baru',
      subtitle: 'Daftar untuk memesan batik reguler, paket bundling, hingga pesanan custom.',
      onBack: busy ? null : _backToLogin,
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Sudah punya akun?', style: AuthLayout.helper),
          TextButton(
            onPressed: busy ? null : _backToLogin,
            child: const Text('Masuk'),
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
              controller: _nameCtrl,
              label: 'Nama Lengkap',
              hint: 'Masukkan nama lengkap',
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !busy,
              autofillHints: const [AutofillHints.name],
              validator: (value) =>
                  value?.trim().isNotEmpty == true ? null : 'Nama wajib diisi',
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _emailCtrl,
              label: 'Alamat Email',
              helperText: 'Kode verifikasi OTP akan dikirim ke email ini.',
              hint: 'nama@email.com',
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (value) =>
                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Masukkan email yang valid',
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _phoneCtrl,
              label: 'Nomor Telepon (opsional)',
              hint: '08xxxxxxxxxx',
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !busy,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              validator: (value) =>
                  value == null ? 'Pilih jenis kelamin' : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jenis kelamin'),
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Laki-laki')),
                DropdownMenuItem(value: 'Female', child: Text('Perempuan')),
              ],
              onChanged: busy
                  ? null
                  : (value) {
                      if (value != null) setState(() => _gender = value);
                    },
            ),
            const SizedBox(height: 16),
            BirthDateField(
              value: _birthDate,
              lastDate: DateTime(today.year, today.month, today.day - 1),
              enabled: !busy,
              onChanged: (value) => setState(() => _birthDate = value),
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _passwordCtrl,
              label: 'Kata Sandi',
              hint: 'Buat kata sandi',
              helperText: 'Minimal 8 karakter',
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !busy,
              obscureText: _obscurePassword,
              autofillHints: const [AutofillHints.newPassword],
              suffixIcon: AuthLayout.visibility(
                _obscurePassword,
                () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (value) => (value?.length ?? 0) < 8
                  ? 'Gunakan minimal 8 karakter'
                  : null,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _confirmPasswordCtrl,
              label: 'Konfirmasi Kata Sandi',
              hint: 'Ulangi kata sandi',
              labelStyle: AuthLayout.label,
              inputStyle: AuthLayout.input,
              enabled: !busy,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _handleRegister(),
              suffixIcon: AuthLayout.visibility(
                _obscureConfirmPassword,
                () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
              ),
              validator: (value) =>
                  value == _passwordCtrl.text ? null : 'Kata sandi tidak cocok',
            ),
            const SizedBox(height: 20),
            AuthButton(
              text: 'Daftar & Kirim OTP',
              onPressed: _handleRegister,
              isLoading: busy,
            ),
          ],
        ),
      ),
    );
  }
}
