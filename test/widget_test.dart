import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_app/app.dart';
import 'package:marketplace_app/services/mock_repository.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:provider/provider.dart';

void main() {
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
}
