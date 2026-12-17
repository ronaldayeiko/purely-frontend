import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:marketplace_app/widgets/segmented_control.dart';
import 'package:provider/provider.dart';

class _ListingsData {
  const _ListingsData(this.items, this.pendingCount);
  final List<Listing> items;
  final int pendingCount;
}

/// Moderation queue: Pending / Approved / Rejected with approve, reject and restore.
class AdminListingsScreen extends StatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  State<AdminListingsScreen> createState() => _AdminListingsScreenState();
}

class _AdminListingsScreenState extends State<AdminListingsScreen> {
  static const _statuses = [
    ListingStatus.pending,
    ListingStatus.approved,
    ListingStatus.rejected,
  ];

  bool _loaded = false;
  int _tab = 0;
  late Future<_ListingsData> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _future = _load();
    }
  }

  Future<_ListingsData> _load() async {
    final repo = context.read<AppState>().repo;
    final items = await repo.moderationQueue(_statuses[_tab]);
    final pending = _tab == 0
        ? items.length
        : (await repo.moderationQueue(ListingStatus.pending)).length;
    return _ListingsData(items, pending);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _select(int i) {
    _tab = i;
    _reload();
  }

  Future<void> _set(Listing l, ListingStatus status, String message) async {
    await context.read<AppState>().repo.setListingStatus(l.id, status);
    if (mounted) showSnack(context, message);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SafeArea(
      bottom: false,
      child: FutureBuilder<_ListingsData>(
        future: _future,
        builder: (context, snap) {
          final data = snap.data;
          final pendingLabel = 'Pending · ${data?.pendingCount ?? 0}';
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              Text(
                'Listings',
                style: TextStyle(
                  color: p.text,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedControl(
                labels: [pendingLabel, 'Approved', 'Rejected'],
                selected: _tab,
                onChanged: _select,
              ),
              const SizedBox(height: 16),
              if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (data == null || data.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'No listings here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, fontSize: 16),
                  ),
                )
              else
                for (final l in data.items)
                  _ModerationCard(listing: l, tab: _tab, onAction: _set),
            ],
          );
        },
      ),
    );
  }
}

typedef _Action = Future<void> Function(
  Listing l,
  ListingStatus status,
  String message,
);

class _ModerationCard extends StatelessWidget {
  const _ModerationCard({
    required this.listing,
    required this.tab,
    required this.onAction,
  });

  final Listing listing;
  final int tab;
  final _Action onAction;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final l = listing;
    final subtitle = '${formatKsh(l.price)} · ${l.sellerName}';

    final (String note, Color noteColor) = switch (tab) {
      0 => (
          l.flags.isEmpty ? 'No flags' : 'Flag: ${l.flags.join(', ')}',
          p.red,
        ),
      1 => ('Live', p.green),
      _ => ('Rejected', p.red),
    };

    final buttons = switch (tab) {
      0 => [
          _Btn(
            'Reject',
            danger: true,
            onPressed: () =>
                onAction(l, ListingStatus.rejected, 'Listing rejected'),
          ),
          _Btn(
            'Approve',
            onPressed: () =>
                onAction(l, ListingStatus.approved, 'Listing approved'),
          ),
        ],
      1 => [
          _Btn(
            'Remove',
            danger: true,
            onPressed: () =>
                onAction(l, ListingStatus.rejected, 'Listing removed'),
          ),
        ],
      _ => [
          _Btn(
            'Restore',
            onPressed: () =>
                onAction(l, ListingStatus.approved, 'Listing restored'),
          ),
        ],
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 84,
              height: 84,
              child: ListingImage(source: l.cover),
            ),
          ),
          const SizedBox(width: 14),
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
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: p.muted, fontSize: 15)),
                const SizedBox(height: 6),
                Text(
                  note,
                  style: TextStyle(
                    color: noteColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final b in buttons) ...[
                      Expanded(child: b),
                      const SizedBox(width: 10),
                    ],
                  ]..removeLast(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn(this.label, {required this.onPressed, this.danger = false});

  final String label;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: danger ? p.field : p.blue,
        foregroundColor: danger ? p.red : Colors.white,
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 42),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }
}
