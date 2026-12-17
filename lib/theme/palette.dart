import 'package:flutter/material.dart';

/// Colour tokens copied from the web prototype's CSS variables (light and dark).
class Palette {
  const Palette({
    required this.bg,
    required this.card,
    required this.text,
    required this.muted,
    required this.blue,
    required this.red,
    required this.green,
    required this.sep,
    required this.field,
    required this.chipOn,
    required this.chipOnText,
    required this.tabBg,
    required this.tabBorder,
    required this.pill,
    required this.blackBtn,
    required this.blackBtnText,
    required this.callBg,
    required this.avatarBg,
    required this.flag,
    required this.flagBg,
    required this.redBg,
    required this.greenBg,
    required this.catPhone,
    required this.catFurn,
    required this.catVeh,
    required this.catFash,
    required this.avatarTints,
  });

  final Color bg, card, text, muted, blue, red, green, sep, field;
  final Color chipOn,
      chipOnText,
      tabBg,
      tabBorder,
      pill,
      blackBtn,
      blackBtnText;
  final Color callBg, avatarBg, flag, flagBg, redBg, greenBg;
  final Color catPhone, catFurn, catVeh, catFash;
  final List<Color> avatarTints;

  static const light = Palette(
    bg: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF1C1C1E),
    muted: Color(0xFF8E8E93),
    blue: Color(0xFF007AFF),
    red: Color(0xFFFF3B30),
    green: Color(0xFF248A3D),
    sep: Color(0xFFE5E5EA),
    field: Color(0xFFEEEEF0),
    chipOn: Color(0xFF1C1C1E),
    chipOnText: Color(0xFFFFFFFF),
    tabBg: Color(0xFFFFFFFF),
    tabBorder: Color(0xFFE5E5EA),
    pill: Color(0xFFEEEEF0),
    blackBtn: Color(0xFF1C1C1E),
    blackBtnText: Color(0xFFFFFFFF),
    callBg: Color(0xFFDCEAFF),
    avatarBg: Color(0xFFE5E5EA),
    flag: Color(0xFFC93400),
    flagBg: Color(0xFFFFEFE6),
    redBg: Color(0xFFFFE5E3),
    greenBg: Color(0xFFDDF5E5),
    catPhone: Color(0xFFDCEAFF),
    catFurn: Color(0xFFFFE6D5),
    catVeh: Color(0xFFDDF5E5),
    catFash: Color(0xFFEEE0FA),
    avatarTints: [
      Color(0xFFD6E6FF),
      Color(0xFFFFE5D3),
      Color(0xFFDAF5E6),
      Color(0xFFEDE2FA),
      Color(0xFFFCE6EA),
    ],
  );

  static const dark = Palette(
    bg: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFF8E8E93),
    blue: Color(0xFF0A84FF),
    red: Color(0xFFFF453A),
    green: Color(0xFF30D158),
    sep: Color(0xFF38383A),
    field: Color(0xFF1C1C1E),
    chipOn: Color(0xFFFFFFFF),
    chipOnText: Color(0xFF000000),
    tabBg: Color(0xFF1C1C1E),
    tabBorder: Color(0xFF2C2C2E),
    pill: Color(0xFF2C2C2E),
    blackBtn: Color(0xFFFFFFFF),
    blackBtnText: Color(0xFF000000),
    callBg: Color(0xFF0C2A4A),
    avatarBg: Color(0xFF2C2C2E),
    flag: Color(0xFFFF9F0A),
    flagBg: Color(0xFF3A2A12),
    redBg: Color(0xFF3A1716),
    greenBg: Color(0xFF113A21),
    catPhone: Color(0xFF1B2A40),
    catFurn: Color(0xFF3A2A1B),
    catVeh: Color(0xFF1B3A2A),
    catFash: Color(0xFF2E2440),
    avatarTints: [
      Color(0xFF1E3354),
      Color(0xFF4A3019),
      Color(0xFF1E3A2C),
      Color(0xFF2D2448),
      Color(0xFF3D1D21),
    ],
  );

  /// Picks the palette that matches the surrounding theme's brightness.
  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
