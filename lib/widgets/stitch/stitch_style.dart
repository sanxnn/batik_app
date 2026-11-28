import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'stitch_symbols.dart';

abstract final class StitchStyle {
  static const border = Color(0xFFE5E7EB);
  static const variant = Color(0xFFEFEFF4);
  static const success = Color(0xFF16A34A);
  static const successTint = Color(0xFFDCFCE7);
  static const warning = Color(0xFFD97706);
  static const warningTint = Color(0xFFFEF3C7);
  static const error = Color(0xFFDC2626);
  static const errorTint = Color(0xFFFEE2E2);
  static const infoTint = Color(0xFFDBEAFE);
  static const onPrimary = Color(0xFF2C2C2C);
  static const pagePadding = EdgeInsets.fromLTRB(16, 16, 16, 32);

  static TextStyle get display =>
      HomeStyle.text(24, weight: FontWeight.w700).copyWith(
        height: 1.2,
        letterSpacing: -.48,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  static TextStyle get h1 =>
      HomeStyle.text(18, weight: FontWeight.w700).copyWith(
        height: 1.25,
        letterSpacing: -.18,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  static TextStyle get h2 =>
      HomeStyle.text(15, weight: FontWeight.w600).copyWith(height: 1.3);
  static TextStyle get body => HomeStyle.text(14).copyWith(height: 1.45);
  static TextStyle get small => HomeStyle.text(13).copyWith(height: 1.4);
  static TextStyle get muted => small.copyWith(color: HomeStyle.muted);
  static TextStyle get label => HomeStyle.text(13, weight: FontWeight.w600);
  static TextStyle get caption => HomeStyle.text(
    12,
    weight: FontWeight.w600,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  static TextStyle get button => HomeStyle.text(15, weight: FontWeight.w600);

  static ButtonStyle primary({TextStyle? textStyle}) => FilledButton.styleFrom(
    backgroundColor: HomeStyle.orange,
    foregroundColor: onPrimary,
    shape: const StadiumBorder(),
    minimumSize: const Size(0, 52),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    textStyle: textStyle ?? button,
  );

  static ButtonStyle outline({bool destructive = false}) =>
      OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: destructive ? error : HomeStyle.ink,
        side: BorderSide(color: destructive ? error : border),
        shape: const StadiumBorder(),
        minimumSize: Size(0, destructive ? 52 : 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        textStyle: destructive ? label : caption,
      );

  static InputDecoration input(String hint, {bool multiline = false}) {
    final radius = BorderRadius.circular(12);
    final transparent = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: HomeStyle.surface,
      hintText: hint,
      hintStyle: body.copyWith(color: HomeStyle.muted),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: multiline ? 16 : 14,
      ),
      constraints: const BoxConstraints(minHeight: 48),
      border: transparent,
      enabledBorder: transparent,
      disabledBorder: transparent,
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: HomeStyle.orange),
      ),
      counterText: '',
    );
  }
}

class StitchBar extends StatelessWidget implements PreferredSizeWidget {
  const StitchBar({
    super.key,
    required this.title,
    this.root = false,
    this.action,
  });
  final String title;
  final bool root;
  final Widget? action;

  @override
  Size get preferredSize => Size.fromHeight(root ? 62 : 65);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    toolbarHeight: preferredSize.height,
    shape: const Border(bottom: BorderSide(color: StitchStyle.border)),
    automaticallyImplyLeading: false,
    titleSpacing: root ? 24 : 16,
    title: root
        ? Text(title, style: StitchStyle.display)
        : Row(
            spacing: 8,
            children: [
              IconButton.filled(
                tooltip: 'Kembali',
                style: IconButton.styleFrom(
                  backgroundColor: HomeStyle.surface,
                  foregroundColor: HomeStyle.ink,
                  minimumSize: const Size.square(48),
                ),
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(StitchSymbols.arrowBack, size: 22),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: StitchStyle.h1,
                ),
              ),
              action ?? const SizedBox(width: 48),
            ],
          ),
  );
}

class StitchPanel extends StatelessWidget {
  const StitchPanel({
    super.key,
    required this.child,
    this.color = HomeStyle.surface,
    this.radius = 12,
    this.padding = const EdgeInsets.all(16),
    this.outlined = false,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: outlined ? Border.all(color: StitchStyle.border) : null,
    ),
    child: child,
  );
}

class StitchPill extends StatelessWidget {
  const StitchPill(this.label, {super.key, required this.color, this.icon});
  final String label;
  final Color color;
  final Widget? icon;

  @override
  Widget build(BuildContext context) => StitchPanel(
    color: color,
    radius: 999,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        ?icon,
        Flexible(child: Text(label, style: StitchStyle.caption)),
      ],
    ),
  );
}

class StitchDashedBorder extends StatelessWidget {
  const StitchDashedBorder({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(foregroundPainter: const _DashedOutline(), child: child);
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(11),
        ),
      );
    final paint = Paint()
      ..color = StitchStyle.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final path in outline.computeMetrics()) {
      for (double offset = 0; offset < path.length; offset += 8) {
        canvas.drawPath(
          path.extractPath(offset, (offset + 4).clamp(0, path.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) => false;
}
