import 'package:flutter/material.dart';

import '../stitch/stitch_style.dart';

enum LifecycleTone { active, neutral, positive, negative, info }

class LifecycleBadge extends StatelessWidget {
  const LifecycleBadge({
    super.key,
    required this.label,
    this.icon,
    this.tone = LifecycleTone.active,
  });

  final String label;
  final IconData? icon;
  final LifecycleTone tone;

  @override
  Widget build(BuildContext context) => StitchPill(
    label,
    color: switch (tone) {
      LifecycleTone.active => StitchStyle.warningTint,
      LifecycleTone.neutral => StitchStyle.variant,
      LifecycleTone.positive => StitchStyle.successTint,
      LifecycleTone.negative => StitchStyle.errorTint,
      LifecycleTone.info => StitchStyle.infoTint,
    },
    icon: icon == null ? null : Icon(icon, size: 16),
  );
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      'pending_payment' => ('Menunggu Pembayaran', LifecycleTone.active),
      'paid' => ('Sudah dibayar', LifecycleTone.info),
      'processing' => ('Diproses', LifecycleTone.info),
      'packing' => ('Dikemas', LifecycleTone.info),
      'shipped' => ('Dikirim', LifecycleTone.info),
      'completed' => ('Selesai', LifecycleTone.positive),
      'cancelled' => ('Dibatalkan', LifecycleTone.negative),
      _ => ('Status belum tersedia', LifecycleTone.neutral),
    };
    return LifecycleBadge(label: label, tone: tone);
  }
}

class RefundStatusBadge extends StatelessWidget {
  const RefundStatusBadge({
    super.key,
    required this.status,
    required this.label,
  });

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) => LifecycleBadge(
    label: label,
    tone: switch (status) {
      'completed' => LifecycleTone.positive,
      'cancelled' || 'rejected' => LifecycleTone.negative,
      'processing' || 'approved' => LifecycleTone.info,
      _ => LifecycleTone.active,
    },
  );
}
