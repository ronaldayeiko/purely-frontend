import 'package:flutter/material.dart';
import 'package:marketplace_app/theme/palette.dart';

/// Plain text page used for Payments and Help & support.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key, required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final text in paragraphs)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                text,
                style: TextStyle(color: p.text, fontSize: 16, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }
}
