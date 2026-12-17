import 'package:flutter/material.dart';
import 'package:marketplace_app/screens/appearance_screen.dart';
import 'package:marketplace_app/screens/info_screen.dart';
import 'package:marketplace_app/screens/marketplace_screens.dart';
import 'package:marketplace_app/screens/my_listings_screen.dart';
import 'package:marketplace_app/screens/orders_screen.dart';
import 'package:marketplace_app/screens/saved_items_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loaded = false;
  late Future<(int, int)> _stats;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _stats = _loadStats();
    }
  }

  Future<(int, int)> _loadStats() async {
    final repo = context.read<AppState>().repo;
    final listings = await repo.myListings();
    final orders = await repo.fetchOrders();
    return (listings.length, orders.length);
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      setState(() {
        _stats = _loadStats();
      });
    }
  }

  Future<void> _editProfile() async {
    final app = context.read<AppState>();
    final user = app.user;
    if (user == null) return;
    final name = TextEditingController(text: user.name);
    final location = TextEditingController(text: user.location);
    final phone = TextEditingController(text: user.phone);
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: location,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (shown to buyers when you call)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save == true && mounted) {
      final updated = await app.repo.updateProfile(
        name: name.text.trim().isEmpty ? null : name.text.trim(),
        location: location.text.trim().isEmpty ? null : location.text.trim(),
        phone: phone.text.trim(),
      );
      if (!mounted) return;
      app.setUser(updated);
      showSnack(context, 'Profile updated');
    }
    name.dispose();
    location.dispose();
    phone.dispose();
  }

  Future<void> _signOut() async {
    final navigator = Navigator.of(context);
    final app = context.read<AppState>();
    navigator.popUntil((route) => route.isFirst);
    await app.repo.signOut();
  }

  Future<void> _pushNotifications() async {
    final service = context.read<AppState>().pushNotifications;
    if (service == null) {
      showSnack(context, 'Push notifications require Firebase setup.');
      return;
    }
    await service.requestPermission();
    if (!mounted) return;
    showSnack(
      context,
      service.enabled
          ? 'Push notifications enabled.'
          : 'Notification permission is off.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = Palette.of(context);
    final user = app.user;
    final themeLabel = switch (app.themeMode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'Automatic',
    };

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          Text(
            'Profile',
            style: TextStyle(
              color: p.text,
              fontSize: 34,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              InitialsAvatar(
                initials: user?.initials ?? '?',
                size: 72,
                color: p.blue,
                textColor: Colors.white,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? '',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${user?.location ?? ''} · Member since ${user?.memberSince ?? ''}',
                      style: TextStyle(color: p.muted, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          FutureBuilder<(int, int)>(
            future: _stats,
            builder: (context, snap) {
              final listings = snap.data?.$1 ?? 0;
              final orders = snap.data?.$2 ?? 0;
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    _Stat(value: '$listings', label: 'Listings'),
                    _Stat(value: '$orders', label: 'Orders'),
                    _Stat(
                      value: (user?.rating ?? 0).toStringAsFixed(1),
                      label: 'Rating',
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _MenuRow(
                  label: 'My listings',
                  onTap: () => _push(const MyListingsScreen()),
                ),
                _MenuRow(
                  label: 'Saved items',
                  onTap: () => _push(const SavedItemsScreen()),
                ),
                _MenuRow(
                  label: 'Orders',
                  onTap: () => _push(const OrdersScreen()),
                ),
                _MenuRow(
                  label: 'Payments',
                  onTap: () => _push(
                    const InfoScreen(
                      title: 'Payments',
                      paragraphs: [
                        'Payments are arranged directly with the seller.',
                        'Meet in a public place and check the item before you pay.',
                        'In-app card and mobile money payments are not available yet.',
                      ],
                    ),
                  ),
                ),
                _MenuRow(
                  label: 'Appearance',
                  value: themeLabel,
                  onTap: () => _push(const AppearanceScreen()),
                ),
                _MenuRow(
                  label: 'Help & support',
                  onTap: () => _push(const HelpScreen()),
                ),
                _MenuRow(
                  label: 'Push notifications',
                  value: app.pushNotifications == null
                      ? 'Firebase only'
                      : app.pushNotifications!.enabled
                          ? 'On'
                          : 'Off',
                  onTap: _pushNotifications,
                ),
                _MenuRow(label: 'Edit profile', onTap: _editProfile),
                _MenuRow(
                  label: 'Delete account',
                  danger: true,
                  onTap: () => _push(const DeleteAccountScreen()),
                ),
                _MenuRow(
                  label: 'Sign out',
                  danger: true,
                  last: true,
                  onTap: _signOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: p.text,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(label, style: TextStyle(color: p.muted, fontSize: 15)),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.label,
    required this.onTap,
    this.value,
    this.danger = false,
    this.last = false,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;
  final bool danger;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          border:
              last ? null : Border(bottom: BorderSide(color: p.sep, width: 1)),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(color: danger ? p.red : p.text, fontSize: 18),
            ),
            const Spacer(),
            if (value != null)
              Text(value!, style: TextStyle(color: p.muted, fontSize: 17)),
            if (!danger) Icon(Icons.chevron_right, color: p.muted),
          ],
        ),
      ),
    );
  }
}
