import 'package:flutter/material.dart';
import 'package:marketplace_app/theme/palette.dart';

/// Circle with initials, used where the design shows "RA", "AM" and so on.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.initials,
    this.size = 44,
    this.color,
    this.textColor,
  });

  final String initials;
  final double size;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? p.avatarBg,
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: textColor ?? p.text,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
