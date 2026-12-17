import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/cart_screen.dart';
import 'package:marketplace_app/screens/auth/login_screen.dart';
import 'package:marketplace_app/screens/filters_screen.dart';
import 'package:marketplace_app/screens/notifications_screen.dart';
import 'package:marketplace_app/screens/product_detail_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/category_chips.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:marketplace_app/widgets/listing_card.dart';
import 'package:marketplace_app/widgets/search_field.dart';
import 'package:provider/provider.dart';

/// "Marketplace" home: search, category chips, filters and the product grid.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onSearchTap});

  final VoidCallback? onSearchTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _categories = [
    'All',
    'Phones',
    'Furniture',
    'Vehicles',
    'Fashion',
  ];

  ListingFilter _filter = const ListingFilter();
  bool _loaded = false;
  late Future<List<Listing>> _future;
  int _unread = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _reload();
      _loadUnread();
    }
  }

  void _reload() {
    setState(() {
      _future = context.read<AppState>().repo.fetchListings(_filter);
    });
  }

  Future<void> _loadUnread() async {
    final items = await context.read<AppState>().repo.notifications();
    if (mounted) setState(() => _unread = items.where((n) => n.unread).length);
  }

  void _selectCategory(String label) {
    _filter = label == 'All'
        ? _filter.copyWith(clearCategory: true)
        : _filter.copyWith(category: label);
    _reload();
  }

  Future<void> _openFilters() async {
    final result = await Navigator.of(context).push<ListingFilter>(
      MaterialPageRoute(builder: (_) => FiltersScreen(initial: _filter)),
    );
    if (result != null) {
      _filter = result;
      _reload();
    }
  }

  Future<void> _open(Listing l) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProductDetailScreen(listing: l)),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = Palette.of(context);
    final district = app.user?.district ?? 'Nairobi';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            Row(
              children: [
                InkWell(
                  key: const Key('marketplace-logo'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(adminMode: true),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Image.asset(
                      'assets/images/purely_logo.png',
                      width: 38,
                      height: 38,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Marketplace',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                _IconWithBadge(
                  icon: Icons.shopping_bag_outlined,
                  count: app.cartCount,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CartScreen()),
                  ),
                ),
                _IconWithBadge(
                  icon: Icons.notifications_none,
                  count: _unread,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                    _loadUnread();
                  },
                ),
                const SizedBox(width: 4),
                InitialsAvatar(initials: app.user?.initials ?? '?', size: 44),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SearchField(
                    hint: 'Search in $district',
                    readOnly: true,
                    onTap: widget.onSearchTap,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Filters',
                  onPressed: _openFilters,
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
            const SizedBox(height: 10),
            CategoryChips(
              labels: _categories,
              selected: _filter.category ?? 'All',
              onSelected: _selectCategory,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Near you',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onSearchTap,
                  child: const Text('See all'),
                ),
              ],
            ),
            FutureBuilder<List<Listing>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load listings. ${snap.error}',
                      style: TextStyle(color: p.muted),
                    ),
                  );
                }
                final items = snap.data ?? const <Listing>[];
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No listings match these filters.',
                      style: TextStyle(color: p.muted),
                    ),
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
          ],
        ),
      ),
    );
  }
}

class _IconWithBadge extends StatelessWidget {
  const _IconWithBadge({
    required this.icon,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(icon: Icon(icon), onPressed: onTap),
        if (count > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: p.red,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
