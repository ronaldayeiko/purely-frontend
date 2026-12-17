import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/category_chips.dart';
import 'package:marketplace_app/widgets/common.dart';
import 'package:marketplace_app/widgets/primary_button.dart';
import 'package:marketplace_app/widgets/segmented_control.dart';
import 'package:provider/provider.dart';

/// Filters sheet from the design. Pops with the chosen ListingFilter.
class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key, required this.initial});

  final ListingFilter initial;

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  static const _categories = [
    'All',
    'Phones',
    'Furniture',
    'Vehicles',
    'Fashion',
  ];
  static const _conditions = ['New', 'Used', 'Any'];

  late ListingFilter _filter = widget.initial;
  late Future<int> _count = _countFor(_filter);

  Future<int> _countFor(ListingFilter f) async =>
      (await context.read<AppState>().repo.fetchListings(f)).length;

  void _update(ListingFilter f) {
    setState(() {
      _filter = f;
      _count = _countFor(f);
    });
  }

  Future<void> _pickDistrict() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Location'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'Anywhere'),
            child: const Text('Anywhere'),
          ),
          for (final d in kDistricts)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d),
              child: Text(d),
            ),
        ],
      ),
    );
    if (choice == null) return;
    _update(
      choice == 'Anywhere'
          ? _filter.copyWith(clearDistrict: true)
          : _filter.copyWith(district: choice),
    );
  }

  Future<void> _pickSort() async {
    final choice = await showModalBottomSheet<ListingSort>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, label) in const [
              (ListingSort.newest, 'Newest first'),
              (ListingSort.priceLow, 'Price: low to high'),
              (ListingSort.priceHigh, 'Price: high to low'),
            ])
              ListTile(
                title: Text(label),
                trailing: _filter.sort == value
                    ? Icon(Icons.check, color: Palette.of(ctx).blue)
                    : null,
                onTap: () => Navigator.pop(ctx, value),
              ),
          ],
        ),
      ),
    );
    if (choice != null) _update(_filter.copyWith(sort: choice));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final found = _conditions.indexOf(_filter.condition);
    final conditionIndex = found < 0 ? 0 : found;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Filters'),
        actions: [
          TextButton(
            onPressed: () => _update(const ListingFilter()),
            child: const Text('Reset'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Label('Category'),
          CategoryChips(
            labels: _categories,
            selected: _filter.category ?? 'All',
            onSelected: (c) => _update(
              c == 'All'
                  ? _filter.copyWith(clearCategory: true)
                  : _filter.copyWith(category: c),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(child: _Label('Price')),
              Text(
                'KSh ${_filter.minPrice.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}'
                ' – ${_filter.maxPrice.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}',
                style: TextStyle(color: p.muted, fontSize: 16),
              ),
            ],
          ),
          RangeSlider(
            min: 0,
            max: 100000,
            divisions: 100,
            values: RangeValues(
              _filter.minPrice.toDouble(),
              _filter.maxPrice.toDouble(),
            ),
            onChanged: (v) => _update(
              _filter.copyWith(
                minPrice: v.start.round(),
                maxPrice: v.end.round(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const _Label('Condition'),
          SegmentedControl(
            labels: _conditions,
            selected: conditionIndex,
            onChanged: (i) =>
                _update(_filter.copyWith(condition: _conditions[i])),
          ),
          const SizedBox(height: 18),
          const _Label('Location'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _filter.district == null
                            ? 'Anywhere'
                            : '${_filter.district}, Nairobi',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Within 10 km',
                        style: TextStyle(color: p.muted, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _pickDistrict,
                  child: const Text('Change'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _Label('Sort by'),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _pickSort,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      switch (_filter.sort) {
                        ListingSort.newest => 'Newest first',
                        ListingSort.priceLow => 'Price: low to high',
                        ListingSort.priceHigh => 'Price: high to low',
                      },
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: p.muted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FutureBuilder<int>(
            future: _count,
            builder: (context, snap) {
              final n = snap.data;
              return PrimaryButton(
                label: n == null
                    ? 'Show items'
                    : 'Show $n ${n == 1 ? 'item' : 'items'}',
                onPressed: () => Navigator.pop(context, _filter),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(
          text,
          style: TextStyle(
            color: Palette.of(context).text,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
