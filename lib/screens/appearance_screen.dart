import 'package:flutter/material.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:provider/provider.dart';

/// Full Appearance page from the design, with light and dark previews.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = Palette.of(context);
    const options = [
      (ThemeMode.light, 'Light'),
      (ThemeMode.dark, 'Dark'),
      (ThemeMode.system, 'Automatic'),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            TextButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.chevron_left),
              label: const Text('Profile', style: TextStyle(fontSize: 19)),
            ),
            Text(
              'Appearance',
              style: TextStyle(
                color: p.text,
                fontSize: 34,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < options.length; i++)
                    InkWell(
                      onTap: () => app.setThemeMode(options[i].$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          border: i == options.length - 1
                              ? null
                              : Border(
                                  bottom: BorderSide(color: p.sep, width: 3),
                                ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              options[i].$2,
                              style: TextStyle(color: p.text, fontSize: 19),
                            ),
                            const Spacer(),
                            if (app.themeMode == options[i].$1)
                              Icon(Icons.check, color: p.blue),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Preview',
              style: TextStyle(
                color: p.muted,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Expanded(child: _MiniPhone(dark: false)),
                SizedBox(width: 20),
                Expanded(child: _MiniPhone(dark: true)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      'Light',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'Dark',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Automatic switches to dark mode at night. You can change it any time.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 15, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPhone extends StatelessWidget {
  const _MiniPhone({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? Colors.black : Colors.white;
    final block = dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
    final bar = dark ? Colors.white : const Color(0xFF1C1C1E);
    return AspectRatio(
      aspectRatio: 0.56,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFD1D1D6),
          ),
        ),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 110,
                height: 12,
                decoration: BoxDecoration(
                  color: bar,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: block,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: block,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: block,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 120,
                height: 10,
                decoration: BoxDecoration(
                  color: block,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
