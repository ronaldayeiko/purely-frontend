import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_app/app.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/filters_screen.dart';
import 'package:marketplace_app/screens/make_offer_sheet.dart';
import 'package:marketplace_app/screens/sell_screen.dart';
import 'package:marketplace_app/services/mock_repository.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:provider/provider.dart';

void main() {
  test('formatKsh adds thousands separators', () {
    expect(formatKsh(38000), 'KSh 38,000');
    expect(formatKsh(4500), 'KSh 4,500');
    expect(formatKsh(999), 'KSh 999');
  });

  test('initialsOf builds two letters', () {
    expect(initialsOf('Ronald Ayeiko'), 'RA');
    expect(initialsOf('Fatuma'), 'F');
  });

  test('offer steps centre on 90% of the asking price', () {
    expect(offerSteps(38000), [32000, 34000, 36000]);
  });

  test('weak listings are flagged for review', () {
    const draft = ListingDraft(
      title: 'Desk',
      price: 100,
      category: 'Furniture',
      location: 'Nairobi',
      condition: 'Used, good',
      description: 'ok',
      imagePaths: ['a.jpg'],
    );
    expect(
      draft.flags,
      containsAll([
        'Price looks too low',
        'Missing condition details',
        'Only one photo',
      ]),
    );
  });

  test('filter keeps only matching listings and sorts by price', () {
    final now = DateTime.now();
    Listing mk(String id, int price) => Listing(
          id: id,
          title: id,
          price: price,
          location: 'Nyali, Mombasa',
          category: 'Fashion',
          description: 'd',
          condition: 'Used, good',
          images: const [],
          sellerId: 's',
          sellerName: 'S',
          sellerRating: 0,
          sellerSince: 2024,
          createdAt: now,
        );
    final out = const ListingFilter(
      sort: ListingSort.priceLow,
      maxPrice: 50000,
    ).apply([mk('a', 40000), mk('b', 4500), mk('c', 90000)]);
    expect(out.map((l) => l.id).toList(), ['b', 'a']);
  });

  testWidgets('app starts on the welcome screen', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(MockMarketRepository()),
        child: const MarketplaceApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
  });

  testWidgets('filters screen shows a result count', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(MockMarketRepository()),
        child: const MaterialApp(home: FiltersScreen(initial: ListingFilter())),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Show 5 items', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('new listing screen renders without framework assertions',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(MockMarketRepository()),
        child: const MaterialApp(home: SellScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New listing'), findsOneWidget);
    await tester.ensureVisible(find.text('Category'));
    await tester.pumpAndSettle();
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Post listing', skipOffstage: false), findsOneWidget);
  });
}
