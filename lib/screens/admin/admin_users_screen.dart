import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/marketplace_screens.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/category_chips.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:marketplace_app/widgets/search_field.dart';
import 'package:marketplace_app/widgets/status_badge.dart';
import 'package:provider/provider.dart';

/// Users with search, status chips and a sheet to verify, flag or suspend.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const _chips = ['All', 'Verified', 'Flagged', 'Suspended'];

  final _search = TextEditingController();
  String _chip = 'All';
  String _query = '';
  bool _loaded = false;
  late Future<List<AppUser>> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _future = _load();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  UserStatus? get _status => switch (_chip) {
        'Verified' => UserStatus.verified,
        'Flagged' => UserStatus.flagged,
        'Suspended' => UserStatus.suspended,
        _ => null,
      };

  Future<List<AppUser>> _load() =>
      context.read<AppState>().repo.adminUsers(status: _status, query: _query);

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final repo = context.read<AppState>().repo;

    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<AppUser>>(
        future: _future,
        builder: (context, snap) {
          final users = snap.data ?? const <AppUser>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              Text(
                'Users',
                style: TextStyle(
                  color: p.text,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                snap.connectionState == ConnectionState.done
                    ? '${users.length} shown'
                    : 'Loading…',
                style: TextStyle(color: p.muted, fontSize: 16),
              ),
              const SizedBox(height: 14),
              SearchField(
                controller: _search,
                hint: 'Search by name',
                onSubmitted: (q) {
                  _query = q.trim();
                  _reload();
                },
              ),
              const SizedBox(height: 12),
              CategoryChips(
                labels: _chips,
                selected: _chip,
                onSelected: (c) {
                  _chip = c;
                  _reload();
                },
              ),
              const SizedBox(height: 14),
              if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (users.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'No users found.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted),
                  ),
                )
              else
                for (var i = 0; i < users.length; i++)
                  _UserRow(
                    user: users[i],
                    tint: p.avatarTints[i % p.avatarTints.length],
                    listingCount: repo.listingCountFor(users[i].id),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AdminUserDetailScreen(user: users[i]),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.tint,
    required this.listingCount,
    required this.onTap,
  });

  final AppUser user;
  final Color tint;
  final Future<int> listingCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (label, tone) = switch (user.status) {
      UserStatus.verified => ('Verified', BadgeTone.good),
      UserStatus.flagged => ('Flagged', BadgeTone.warn),
      UserStatus.suspended => ('Suspended', BadgeTone.bad),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                InitialsAvatar(initials: user.initials, size: 54, color: tint),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      FutureBuilder<int>(
                        future: listingCount,
                        builder: (_, snap) => Text(
                          '${snap.data ?? 0} listings · Joined ${monthYear(user.joinedAt)}',
                          style: TextStyle(color: p.muted, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(label: label, tone: tone),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
