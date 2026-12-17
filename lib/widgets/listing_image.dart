import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:marketplace_app/theme/palette.dart';

/// Shows a listing photo from a bundled asset, a network URL or a local file.
class ListingImage extends StatelessWidget {
  const ListingImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
  });

  final String source;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    Widget fallback(BuildContext _, Object __, StackTrace? ___) => ColoredBox(
      color: p.field,
      child: Icon(Icons.image_outlined, color: p.muted),
    );

    if (source.isEmpty) return fallback(context, '', null);
    if (source.startsWith('assets/')) {
      return Image.asset(source, fit: fit, errorBuilder: fallback);
    }
    if (source.startsWith('http')) {
      return Image.network(source, fit: fit, errorBuilder: fallback);
    }
    if (kIsWeb) {
      return Image.network(source, fit: fit, errorBuilder: fallback);
    }
    return Image.file(File(source), fit: fit, errorBuilder: fallback);
  }
}
