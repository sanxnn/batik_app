import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../home/home_style.dart';
import 'stitch_style.dart';
import 'stitch_symbols.dart';

class StitchIdentity extends StatelessWidget {
  const StitchIdentity({
    super.key,
    required this.user,
    this.showEmail = false,
    this.action,
  });

  final UserModel? user;
  final bool showEmail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => StitchPanel(
    radius: 16,
    child: Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: HomeStyle.peach,
          child: Text(
            user?.initials ?? 'AP',
            style: StitchStyle.h1.copyWith(color: HomeStyle.link),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                user?.name ?? 'Akun pelanggan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: StitchStyle.h2,
              ),
              if (showEmail && user != null)
                Text(
                  user!.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StitchStyle.muted,
                ),
              if (user?.isEmailVerified == true)
                const StitchPill(
                  'Terverifikasi',
                  color: StitchStyle.successTint,
                  icon: Icon(
                    StitchSymbols.checkCircle,
                    size: 14,
                    fill: 1,
                    color: StitchStyle.success,
                  ),
                ),
            ],
          ),
        ),
        if (action != null) ...[const SizedBox(width: 8), action!],
      ],
    ),
  );
}
