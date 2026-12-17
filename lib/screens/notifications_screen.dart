import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/common.dart';
import 'package:marketplace_app/widgets/segmented_control.dart';
import 'package:provider/provider.dart';

/// Notifications with All / Offers / Messages filter and "Mark all read".
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loaded = false;
  int _filter = 0;
  late Future<List<AppNotification>> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _future = _load();
    }
  }

  Future<List<AppNotification>> _load() =>
      context.read<AppState>().repo.notifications();

  Future<void> _markAll() async {
    await context.read<AppState>().repo.markAllNotificationsRead();
    setState(() {
      _future = _load();
    });
  }

  bool _matches(AppNotification n) => switch (_filter) {
        1 => n.kind == NotifKind.offer,
        2 => n.kind == NotifKind.message,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<AppNotification>>(
          future: _future,
          builder: (context, snap) {
            final all = snap.data ?? const <AppNotification>[];
            final shown = all.where(_matches).toList();
            final fresh = shown.where((n) => n.isNew).toList();
            final earlier = shown.where((n) => !n.isNew).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Notifications',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _markAll,
                      child: const Text('Mark all read'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SegmentedControl(
                  labels: const ['All', 'Offers', 'Messages'],
                  selected: _filter,
                  onChanged: (i) => setState(() => _filter = i),
                ),
                const SizedBox(height: 16),
                if (snap.connectionState != ConnectionState.done)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (shown.isEmpty)
                  const EmptyState(
                    icon: Icons.notifications_none,
                    title: 'You are all caught up',
                  )
                else ...[
                  for (final n in fresh) _NotifRow(n: n),
                  if (earlier.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 10),
                      child: Text(
                        'Earlier',
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    for (final n in earlier) _NotifRow(n: n),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NotifRow extends StatelessWidget {
  const _NotifRow({required this.n});

  final AppNotification n;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (Color tint, Widget glyph) = switch (n.kind) {
      NotifKind.offer => (
          p.avatarTints[0],
          const Text(
            'KSh',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      NotifKind.approved => (
          p.greenBg,
          Icon(Icons.check, color: p.text, size: 22),
        ),
      NotifKind.priceDrop => (
          p.avatarTints[1],
          Icon(Icons.arrow_downward, color: p.text, size: 22),
        ),
      NotifKind.message => (
          p.avatarTints[3],
          Icon(Icons.more_horiz, color: p.text, size: 22),
        ),
      NotifKind.verify => (
          p.flagBg,
          Text(
            '!',
            style: TextStyle(
              color: p.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (n.unread)
            Positioned(
              left: -12,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: p.blue,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tint,
                    shape: BoxShape.circle,
                  ),
                  child: glyph,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            shortDate(n.createdAt),
                            style: TextStyle(color: p.muted, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        n.body,
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 16,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
