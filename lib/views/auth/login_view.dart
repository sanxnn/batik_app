import 'package:batik_app/widgets/auth/auth_button.dart';
import 'package:batik_app/widgets/auth/auth_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../widgets/common/form_error.dart';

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

    final success = await controller.login(
      _emailCtrl.text.trim(),
      _passwordCtrl.text,
    );

    if (!mounted) return;

    if (success) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      setState(() => _submitError = controller.errorMessage ?? 'Login gagal');
    }
  }

  static const _ink = Color(0xFF141416);
  static const _muted = Color(0xFF5A5F6B);
  static const _surface = Color(0xFFF6F5F8);
  static const _orange = Color(0xFFEB6D36);
  static const _link = Color(0xFFBC4312);
  static const _label = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.33,
    color: _ink,
  );
  static const _input = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 14,
    letterSpacing: 0,
    color: _ink,
  );

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthController>().isLoading;
    final theme = Theme.of(context);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    );
    final linkStyle = TextButton.styleFrom(
      foregroundColor: _link,
      minimumSize: const Size(0, 48),
      visualDensity: VisualDensity.standard,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: _label.copyWith(color: _link),
    );

    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          hintStyle: _input.copyWith(color: _muted),
          prefixIconConstraints: const BoxConstraints.tightFor(
            width: 45,
            height: 48,
          ),
          suffixIconConstraints: const BoxConstraints.tightFor(
            width: 48,
            height: 48,
          ),
          border: fieldBorder,
          focusedBorder: fieldBorder.copyWith(
            borderSide: const BorderSide(color: _link),
          ),
          errorBorder: fieldBorder.copyWith(
            borderSide: BorderSide(color: theme.colorScheme.error),
          ),
          focusedErrorBorder: fieldBorder.copyWith(
            borderSide: BorderSide(color: theme.colorScheme.error),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Kembali',
                            onPressed: Navigator.canPop(context)
                                ? () => Navigator.maybePop(context)
                                : null,
                            style: IconButton.styleFrom(
                              backgroundColor: _surface,
                              disabledBackgroundColor: _surface,
                              fixedSize: const Size.square(48),
                            ),
                            icon: const _LoginIcon('back'),
                          ),
                          Semantics(
                            image: true,
                            label: 'Lambang Batik Rubung Kuning',
                            child: Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBECE8),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const _LoginIcon('brand'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        'Selamat Datang Kembali',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          letterSpacing: -0.48,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Masuk ke akun Anda untuk melanjutkan belanja batik '
                        'dan memantau pesanan.',
                        style: _input.copyWith(color: _muted, height: 1.45),
                      ),
                      const SizedBox(height: 25),
                      AutofillGroup(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_submitError case final message?)
                                FormError(message),
                              AuthTextField(
                                controller: _emailCtrl,
                                label: 'Email',
                                hint: 'nama@email.com',
                                prefixIcon: const _LoginIcon(
                                  'email',
                                  leading: true,
                                ),
                                labelStyle: _label,
                                inputStyle: _input,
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
                                prefixIcon: const _LoginIcon(
                                  'lock',
                                  leading: true,
                                ),
                                labelStyle: _label,
                                inputStyle: _input,
                                enabled: !isLoading,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan kata sandi'
                                      : 'Sembunyikan kata sandi',
                                  onPressed: () => setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  }),
                                  icon: _obscurePassword
                                      ? const _LoginIcon('eye')
                                      : const Icon(
                                          Icons.visibility_off_outlined,
                                          size: 20,
                                          color: _muted,
                                        ),
                                ),
                                validator: (value) =>
                                    value == null || value.isEmpty
                                    ? 'Kata sandi wajib diisi'
                                    : null,
                                onSubmitted: (_) => _handleLogin(),
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  style: linkStyle,
                                  onPressed: isLoading
                                      ? null
                                      : () => Navigator.pushNamed(
                                          context,
                                          '/forgot-password',
                                        ),
                                  child: const Text('Lupa Kata Sandi?'),
                                ),
                              ),
                              const SizedBox(height: 20),
                              AuthButton(
                                text: 'Masuk',
                                style: FilledButton.styleFrom(
                                  backgroundColor: _orange,
                                  foregroundColor: const Color(0xFF2C2C2C),
                                  minimumSize: const Size(0, 52),
                                  visualDensity: VisualDensity.standard,
                                  shape: const StadiumBorder(),
                                  textStyle: _label.copyWith(fontSize: 15),
                                ),
                                isLoading: isLoading,
                                onPressed: _handleLogin,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Belum punya akun?',
                          style: _label.copyWith(
                            color: _muted,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                          ),
                        ),
                        TextButton(
                          style: linkStyle,
                          onPressed: isLoading
                              ? null
                              : () => Navigator.pushNamed(context, '/register'),
                          child: const Text('Daftar Sekarang'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginIcon extends StatelessWidget {
  const _LoginIcon(this.name, {this.leading = false});

  final String name;
  final bool leading;

  @override
  Widget build(BuildContext context) {
    final icon = SvgPicture.asset('assets/images/login/$name.svg');
    return leading
        ? Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: icon,
            ),
          )
        : icon;
  }
}
