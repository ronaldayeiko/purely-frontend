import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/bar_chart.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:provider/provider.dart';

class _OverviewData {
  const _OverviewData(this.stats, this.review);
  final AdminStats stats;
  final List<Listing> review;
}

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({super.key, required this.onReview});

  final VoidCallback onReview;

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  bool _loaded = false;
  late Future<_OverviewData> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _future = _load();
    }
  }

  Future<_OverviewData> _load() async {
    final repo = context.read<AppState>().repo;
    final stats = await repo.adminStats();
    final review = await repo.moderationQueue(ListingStatus.pending);
    return _OverviewData(stats, review);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final app = context.watch<AppState>();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return SafeArea(
      bottom: false,
      child: FutureBuilder<_OverviewData>(
        future: _future,
        builder: (context, snap) {
          final data = snap.data;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _future = _load();
              });
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Overview',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Admin · ${app.user?.district ?? 'Nairobi'} marketplace',
                            style: TextStyle(color: p.muted, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                    InitialsAvatar(
                      initials: app.user?.initials ?? '?',
                      size: 44,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (snap.connectionState != ConnectionState.done)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snap.hasError)
                  Text(
                    'Could not load overview: ${snap.error}',
                    style: TextStyle(color: p.red),
                  )
                else if (data != null) ...[
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.45,
                    children: [
                      _Kpi(
                        value: '${data.stats.activeListings}',
                        label: 'Active listings',
                      ),
                      _Kpi(value: '${data.stats.newToday}', label: 'New today'),
                      _Kpi(
                        value: '${data.stats.registeredUsers}',
                        label: 'Registered users',
                      ),
                      _Kpi(
                        value: '${data.stats.openReports}',
                        label: 'Open reports',
                        alert: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Listings this week',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  BarChart(labels: days, values: data.stats.weekly),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Needs review',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onReview,
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  if (data.review.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Nothing waiting for review.',
                        style: TextStyle(color: p.muted),
                      ),
                    ),
                  for (final l in data.review.take(3))
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 70,
                              height: 70,
                              child: ListingImage(source: l.cover),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.title,
                                  style: TextStyle(
                                    color: p.text,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Flagged · ${l.flags.isEmpty ? 'needs a check' : l.flags.first.toLowerCase()}',
                                  style: TextStyle(
                                    color: p.flag,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            onPressed: widget.onReview,
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('Review'),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.value, required this.label, this.alert = false});

  final String value;
  final String label;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: alert ? p.red : p.text,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: p.muted, fontSize: 15)),
        ],
      ),
    );
  }
}
