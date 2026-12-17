import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/product_detail_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/widgets/common.dart';
import 'package:marketplace_app/widgets/listing_card.dart';
import 'package:provider/provider.dart';

class SavedItemsScreen extends StatefulWidget {
  const SavedItemsScreen({super.key});

  @override
  State<SavedItemsScreen> createState() => _SavedItemsScreenState();
}

class _SavedItemsScreenState extends State<SavedItemsScreen> {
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

  Future<List<Listing>> _load() =>
      context.read<AppState>().repo.savedListings();

  Future<void> _open(Listing l) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProductDetailScreen(listing: l)),
    );
    if (mounted) {
      setState(() {
        _future = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved items')),
      body: FutureBuilder<List<Listing>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? const <Listing>[];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.favorite_border,
              title: 'Nothing saved yet',
              subtitle: 'Tap the heart on a listing to save it here.',
            );
          }
          return GridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 11,
            childAspectRatio: 0.7,
            children: [
              for (final l in items)
                ListingCard(listing: l, onTap: () => _open(l)),
            ],
          );
        },
      ),
    );
  }
}
