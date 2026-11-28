import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../widgets/home/home_style.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreSession());
  }

  Future<void> _restoreSession() async {
    if (!mounted) return;
    final controller = context.read<AuthController>();
    final nextRoute = await controller.determineInitialRoute();
    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      nextRoute,
      arguments: nextRoute == '/verify-email'
          ? controller.pendingVerificationEmail ?? controller.user?.email
          : null,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HomeStyle.surface,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset('assets/images/login/brand.svg', width: 64),
              const SizedBox(height: 16),
              Text(
                'Batik Rubung Kuning',
                textAlign: TextAlign.center,
                style: HomeStyle.text(24, weight: FontWeight.w700),
              ),
              const SizedBox(height: 24),
              const CircularProgressIndicator(
                color: HomeStyle.link,
                semanticsLabel: 'Memuat aplikasi',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
