import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../widgets/auth/auth_button.dart';
import '../widgets/auth/birth_date_field.dart';
import '../widgets/common/address_chrome.dart';
import '../widgets/common/form_error.dart';
import '../widgets/stitch/stitch_identity.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/stitch/stitch_symbols.dart';

class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late String _gender;
  DateTime? _birthDate;
  String? _submitError;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final user = context.read<AuthController>().user;
      if (user != null) {
        _nameCtrl.text = user.name;
        _emailCtrl.text = user.pendingEmail ?? user.email;
        _phoneCtrl.text = user.phone ?? '';
        _gender = user.gender == 'Female' ? 'Female' : 'Male';
        _birthDate = user.birthDate;
        _isInitialized = true;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;
    final birthDate = _birthDate;
    if (birthDate == null) {
      setState(
        () => _submitError = 'Isi tanggal lahir untuk menyimpan profil.',
      );
      return;
    }

    final controller = context.read<AuthController>();
    if (controller.isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);
    final success = await controller.updateProfile(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      gender: _gender,
      birthDate: birthDate,
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
    );

    if (!mounted) return;

    if (!success) {
      setState(
        () => _submitError =
            controller.errorMessage ?? 'Profil gagal diperbarui.',
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil berhasil diperbarui.')),
    );

    final verificationEmail = controller.pendingVerificationEmail;
    if (verificationEmail != null) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/verify-email',
        (_) => false,
        arguments: verificationEmail,
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final busy = auth.isLoading;
    final user = auth.user;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const StitchBar(title: 'Ubah Profil & Email'),
      bottomNavigationBar: !_isInitialized
          ? null
          : AddressFooter(
              child: AuthButton(
                text: 'Simpan Perubahan',
                style: StitchStyle.primary(),
                onPressed: _handleUpdate,
                isLoading: busy,
              ),
            ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: StitchStyle.pagePadding,
          children: [
            if (!_isInitialized)
              Text('Profil belum tersedia.', style: StitchStyle.small)
            else ...[
              StitchIdentity(user: user),
              const SizedBox(height: 16),
              if (_submitError case final message?) FormError(message),
              _field(
                label: 'Nama Lengkap',
                hint: 'Masukkan nama lengkap',
                controller: _nameCtrl,
                enabled: !busy,
                autofill: AutofillHints.name,
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Nama wajib diisi',
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Nomor Telepon',
                hint: '08xxxxxxxxxx',
                controller: _phoneCtrl,
                enabled: !busy,
                autofill: AutofillHints.telephoneNumber,
                keyboard: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Alamat Email',
                hint: 'nama@email.com',
                controller: _emailCtrl,
                enabled: !busy,
                autofill: AutofillHints.email,
                keyboard: TextInputType.emailAddress,
                validator: (value) =>
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value?.trim() ?? '')
                    ? null
                    : 'Masukkan email yang valid',
              ),
              const SizedBox(height: 8),
              StitchPanel(
                color: StitchStyle.warningTint,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    const Icon(
                      StitchSymbols.warning,
                      size: 20,
                      color: StitchStyle.warning,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            'Verifikasi Email Ulang',
                            style: StitchStyle.label,
                          ),
                          Text(
                            'Mengganti alamat email akan mengirimkan kode OTP ke email baru dan memerlukan verifikasi ulang sebelum aktif.',
                            style: StitchStyle.small,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (user?.birthDate == null) ...[
                const SizedBox(height: 16),
                BirthDateField(
                  value: _birthDate,
                  enabled: !busy,
                  onChanged: (date) => setState(() => _birthDate = date),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool enabled,
    required String autofill,
    TextInputType? keyboard,
    FormFieldValidator<String>? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Text(label, style: StitchStyle.label),
      Semantics(
        label: label,
        child: TextFormField(
          controller: controller,
          enabled: enabled,
          validator: validator,
          keyboardType: keyboard,
          autofillHints: [autofill],
          style: StitchStyle.body,
          decoration: StitchStyle.input(hint),
        ),
      ),
    ],
  );
}
