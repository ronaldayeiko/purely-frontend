import 'package:flutter/material.dart';
import 'package:marketplace_app/theme/palette.dart';

enum BadgeTone { good, warn, bad, neutral }

/// Coloured pill used for user status, listing status and report reasons.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, fg) = switch (tone) {
      BadgeTone.good => (p.greenBg, p.green),
      BadgeTone.warn => (p.flagBg, p.flag),
      BadgeTone.bad => (p.redBg, p.red),
      BadgeTone.neutral => (p.field, p.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}
