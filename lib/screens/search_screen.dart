import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/product_detail_screen.dart';
import 'package:marketplace_app/screens/marketplace_screens.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/listing_card.dart';
import 'package:marketplace_app/widgets/search_field.dart';
import 'package:provider/provider.dart';

/// Search tab: recent searches, popular categories and results.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final List<String> _recent = [
    'Samsung Galaxy S23',
    'Sofa set',
    'Mountain bike',
  ];
  Future<List<Listing>>? _results;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _run(ListingFilter filter) {
    setState(() {
      _results = context.read<AppState>().repo.fetchListings(filter);
    });
  }

  void _runQuery(String q) {
    final query = q.trim();
    if (query.isEmpty) return;
    if (!_recent.contains(query)) _recent.insert(0, query);
    _controller.text = query;
    _run(ListingFilter(query: query));
  }

  void _runCategory(String category) {
    _controller.clear();
    _run(ListingFilter(category: category));
  }

  void _reset() {
    _controller.clear();
    setState(() => _results = null);
  }

  Future<void> _open(Listing l) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProductDetailScreen(listing: l)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: SearchField(
                  controller: _controller,
                  onSubmitted: _runQuery,
                ),
              ),
              TextButton(
                onPressed: _reset,
                child: const Text('Cancel', style: TextStyle(fontSize: 17)),
              ),
            ],
          ),
          if (_results != null) ..._resultSection(p) else ..._idleSection(p),
        ],
      ),
    );
  }

  List<Widget> _idleSection(Palette p) {
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              'Recent',
              style: TextStyle(
                color: p.text,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(_recent.clear),
            child: const Text('Clear'),
          ),
        ],
      ),
      if (_recent.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text('No recent searches', style: TextStyle(color: p.muted)),
        ),
      for (var i = 0; i < _recent.length; i++) ...[
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _runQuery(_recent[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    _recent[i],
                    style: TextStyle(color: p.text, fontSize: 19),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.close, color: p.muted),
              onPressed: () => setState(() => _recent.removeAt(i)),
            ),
          ],
        ),
        Divider(height: 3, thickness: 3, color: p.sep),
      ],
      const SizedBox(height: 22),
      Text(
        'Popular categories',
        style: TextStyle(
          color: p.text,
          fontSize: 21,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.6,
        children: [
          _CategoryTile(
            label: 'Phones & Tablets',
            color: p.catPhone,
            onTap: () => _runCategory('Phones'),
          ),
          _CategoryTile(
            label: 'Furniture',
            color: p.catFurn,
            onTap: () => _runCategory('Furniture'),
          ),
          _CategoryTile(
            label: 'Vehicles',
            color: p.catVeh,
            onTap: () => _runCategory('Vehicles'),
          ),
          _CategoryTile(
            label: 'Fashion',
            color: p.catFash,
            onTap: () => _runCategory('Fashion'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _resultSection(Palette p) {
    return [
      const SizedBox(height: 16),
      FutureBuilder<List<Listing>>(
        future: _results,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snap.hasError) {
            return OfflineContent(
              onRetry: () => _run(ListingFilter(query: _controller.text)),
            );
          }
          final items = snap.data ?? const <Listing>[];
          if (items.isEmpty) {
            return NoResultsContent(
              query: _controller.text,
              onBrowse: _reset,
            );
          }
          return GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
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
    ];
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Text(
              label,
              style: TextStyle(
                color: p.text,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
