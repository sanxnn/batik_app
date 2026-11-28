import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
    this.onBack,
    this.badge,
    this.email,
    this.subtitleSuffix,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;
  final VoidCallback? onBack;
  final String? badge;
  final String? email;
  final String? subtitleSuffix;

  static const ink = Color(0xFF141416);
  static const muted = Color(0xFF5A5F6B);
  static const surface = Color(0xFFF6F5F8);
  static const orange = Color(0xFFEB6D36);
  static const link = Color(0xFFBC4312);
  static const peach = Color(0xFFFBECE8);

  static const label = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.33,
    color: ink,
  );
  static const input = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 14,
    letterSpacing: 0,
    color: ink,
  );
  static final helper = label.copyWith(
    fontWeight: FontWeight.w400,
    color: muted,
    height: 1.4,
  );

  static Widget asset(String name) =>
      SvgPicture.asset('assets/images/login/$name.svg');

  static Widget visibility(bool hidden, VoidCallback toggle) => IconButton(
    tooltip: hidden ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
    onPressed: toggle,
    icon: hidden
        ? asset('eye')
        : const Icon(Icons.visibility_off_outlined, size: 20, color: muted),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    );
    final subtitleStyle = input.copyWith(color: muted, height: 1.45);
    final smallBadge = badge == 'forgot-password';
    final address = email;
    final suffix = subtitleSuffix;

    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          hintStyle: input.copyWith(color: muted),
          helperStyle: helper,
          prefixIconConstraints: const BoxConstraints.tightFor(
            width: 45,
            height: 48,
          ),
          suffixIconConstraints: const BoxConstraints.tightFor(
            width: 48,
            height: 48,
          ),
          border: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: link),
          ),
          errorBorder: border.copyWith(
            borderSide: BorderSide(color: theme.colorScheme.error),
          ),
          focusedErrorBorder: border.copyWith(
            borderSide: BorderSide(color: theme.colorScheme.error),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: const Color(0xFF2C2C2C),
            minimumSize: const Size(0, 52),
            visualDensity: VisualDensity.standard,
            shape: const StadiumBorder(),
            textStyle: label.copyWith(fontSize: 15),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: link,
            minimumSize: const Size(0, 48),
            visualDensity: VisualDensity.standard,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            textStyle: label,
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 508),
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (viewport.maxHeight - 64).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (onBack != null)
                                  IconButton(
                                    tooltip: 'Kembali',
                                    onPressed: onBack,
                                    style: IconButton.styleFrom(
                                      backgroundColor: surface,
                                      fixedSize: const Size.square(48),
                                    ),
                                    icon: asset('back'),
                                  )
                                else
                                  const SizedBox.square(dimension: 48),
                                Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: peach,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: asset('brand'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            if (badge case final name?) ...[
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  width: smallBadge ? 56 : 64,
                                  height: smallBadge ? 56 : 64,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: smallBadge ? surface : peach,
                                    borderRadius: BorderRadius.circular(
                                      smallBadge ? 16 : 32,
                                    ),
                                  ),
                                  child: asset(name),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: input.copyWith(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  letterSpacing: -0.48,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text.rich(
                              TextSpan(
                                text: subtitle,
                                children: [
                                  if (address != null)
                                    TextSpan(text: address, style: label),
                                  if (suffix != null) TextSpan(text: suffix),
                                ],
                              ),
                              style: subtitleStyle,
                            ),
                            const SizedBox(height: 24),
                            AutofillGroup(child: child),
                          ],
                        ),
                        if (footer case final bottom?)
                          Padding(
                            padding: const EdgeInsets.only(top: 32),
                            child: Center(child: bottom),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
