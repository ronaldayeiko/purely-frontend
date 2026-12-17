import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/product_detail_screen.dart';
import 'package:marketplace_app/screens/sell_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/common.dart';
import 'package:marketplace_app/widgets/status_badge.dart';
import 'package:provider/provider.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  bool _loaded = false;
  late Future<List<Listing>> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _future = _load();
    }
  }

  Future<List<Listing>> _load() => context.read<AppState>().repo.myListings();

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _open(Listing l) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProductDetailScreen(listing: l)),
    );
    if (mounted) _reload();
  }

  Future<void> _edit(Listing l) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => SellScreen(existing: l)));
    if (mounted) _reload();
  }

  Future<void> _delete(Listing l) async {
    final ok = await confirmAction(
      context,
      title: 'Delete listing?',
      body: '"${l.title}" will be removed for buyers. This cannot be undone.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().repo.deleteListing(l.id);
    if (mounted) showSnack(context, 'Listing deleted');
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My listings')),
      body: FutureBuilder<List<Listing>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? const <Listing>[];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.sell_outlined,
              title: 'No listings yet',
              subtitle: 'Tap Sell to post your first item.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final l = items[i];
              final (label, tone) = switch (l.status) {
                ListingStatus.approved => ('Live', BadgeTone.good),
                ListingStatus.pending => ('In review', BadgeTone.warn),
                ListingStatus.rejected => ('Rejected', BadgeTone.bad),
              };
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _open(l),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      ListingThumb(source: l.cover, size: 64),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.title,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              formatKsh(l.price),
                              style: TextStyle(color: p.muted, fontSize: 14),
                            ),
                            const SizedBox(height: 6),
                            StatusBadge(label: label, tone: tone),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) => v == 'edit' ? _edit(l) : _delete(l),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
