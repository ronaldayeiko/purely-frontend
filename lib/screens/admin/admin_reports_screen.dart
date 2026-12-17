import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/marketplace_screens.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/category_chips.dart';
import 'package:marketplace_app/widgets/common.dart';
import 'package:marketplace_app/widgets/status_badge.dart';
import 'package:provider/provider.dart';

/// Reports grouped per listing. Dismiss keeps the listing; Remove takes it down.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  static const _chips = ['Open', 'Listings', 'Users', 'Resolved'];

  String _chip = 'Open';
  bool _loaded = false;
  late Future<List<AdminReport>> _open;
  late Future<List<AdminReport>> _resolved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _reload();
    }
  }

  void _reload() {
    final repo = context.read<AppState>().repo;
    setState(() {
      _open = repo.adminReports(resolved: false);
      _resolved = repo.adminReports(resolved: true);
    });
  }

  Future<void> _resolve(AdminReport r, {required bool remove}) async {
    await context.read<AppState>().repo.resolveReport(
          r.listingId,
          removeListing: remove,
        );
    if (mounted) {
      showSnack(context, remove ? 'Listing removed' : 'Report dismissed');
    }
    _reload();
  }

  (String, BadgeTone) _tagFor(String reason) => switch (reason) {
        'Suspected scam' => (reason, BadgeTone.bad),
        'Prohibited item' || 'Misleading photos' => (reason, BadgeTone.warn),
        _ => (reason, BadgeTone.neutral),
      };

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final showsOpen = _chip == 'Open' || _chip == 'Listings';
    final showsResolved = _chip == 'Resolved';
    final future = showsResolved ? _resolved : _open;

    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<AdminReport>>(
        future: future,
        builder: (context, snap) {
          final rows = (_chip == 'Users')
              ? const <AdminReport>[]
              : (snap.data ?? const <AdminReport>[]);
          final openCount =
              _chip == 'Open' || _chip == 'Listings' ? rows.length : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reports',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RiskFlagsScreen(),
                      ),
                    ),
                    child: const Text('Risk flags'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                openCount == null
                    ? 'Showing ${rows.length} resolved'
                    : '$openCount open · ${showsOpen ? 'latest first' : ''}',
                style: TextStyle(color: p.muted, fontSize: 16),
              ),
              const SizedBox(height: 14),
              CategoryChips(
                labels: _chips,
                selected: _chip,
                onSelected: (c) => setState(() => _chip = c),
              ),
              const SizedBox(height: 14),
              if (_chip == 'Users')
                const EmptyState(
                  icon: Icons.person_outline,
                  title: 'No user reports',
                  subtitle: 'Reports about accounts will appear here.',
                )
              else if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (rows.isEmpty)
                EmptyState(
                  icon: Icons.check_circle_outline,
                  title: showsResolved
                      ? 'No resolved reports yet'
                      : 'No open reports',
                )
              else
                for (final r in rows)
                  _ReportCard(
                    report: r,
                    tag: _tagFor(r.reason),
                    onDismiss:
                        showsResolved ? null : () => _resolve(r, remove: false),
                    onRemove:
                        showsResolved ? null : () => _resolve(r, remove: true),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.tag,
    this.onDismiss,
    this.onRemove,
  });

  final AdminReport report;
  final (String, BadgeTone) tag;
  final VoidCallback? onDismiss;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final r = report;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(label: tag.$1, tone: tag.$2),
              const Spacer(),
              Text(
                shortDate(r.latest),
                style: TextStyle(color: p.muted, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            r.listingTitle,
            style: TextStyle(
              color: p.text,
              fontSize: 21,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Reported by ${r.reporterName} · ${r.count} ${r.count == 1 ? 'report' : 'reports'}',
            style: TextStyle(color: p.muted, fontSize: 15),
          ),
          if (onDismiss != null && onRemove != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: onDismiss,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.field,
                      foregroundColor: p.text,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Dismiss'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onRemove,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.red,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Remove listing'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
