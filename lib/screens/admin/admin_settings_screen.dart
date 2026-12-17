import 'package:flutter/material.dart';
import 'package:marketplace_app/screens/appearance_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:provider/provider.dart';

class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final navigator = Navigator.of(context);
    final repo = context.read<AppState>().repo;
    navigator.popUntil((r) => r.isFirst);
    await repo.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final user = context.watch<AppState>().user;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Text(
            'Settings',
            style: TextStyle(
              color: p.text,
              fontSize: 34,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                InitialsAvatar(
                  initials: user?.initials ?? '?',
                  size: 56,
                  color: p.blue,
                  textColor: Colors.white,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? '',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(color: p.muted, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Administrator',
                        style: TextStyle(
                          color: p.blue,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                ListTile(
                  title: Text('Appearance', style: TextStyle(color: p.text)),
                  trailing: Icon(Icons.chevron_right, color: p.muted),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AppearanceScreen(),
                    ),
                  ),
                ),
                Divider(height: 1, color: p.sep),
                ListTile(
                  title: Text('Sign out', style: TextStyle(color: p.red)),
                  onTap: () => _signOut(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
