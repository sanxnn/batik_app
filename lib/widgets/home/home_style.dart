import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

abstract final class HomeStyle {
  static const ink = Color(0xFF141416);
  static const charcoal = Color(0xFF1F242B);
  static const muted = Color(0xFF5A5F6B);
  static const surface = Color(0xFFF6F5F8);
  static const peach = Color(0xFFFBECE8);
  static const orange = Color(0xFFEB6D36);
  static const link = Color(0xFFBC4312);

  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = ink,
  }) => TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    letterSpacing: 0,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.33,
  );

  static Widget icon(String name, {Color? color}) => SvgPicture.asset(
    'assets/images/home/$name.svg',
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color, BlendMode.srcIn),
  );
}
