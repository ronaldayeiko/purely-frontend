import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:marketplace_app/app.dart';
import 'package:marketplace_app/services/firebase_repository.dart';
import 'package:marketplace_app/services/api_repository.dart';
import 'package:marketplace_app/services/market_repository.dart';
import 'package:marketplace_app/services/push_notification_service.dart';
import 'package:marketplace_app/screens/notifications_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:provider/provider.dart';

const bool useFirebase = false;
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000/api',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final navigatorKey = GlobalKey<NavigatorState>();
  final MarketRepository repo = useFirebase
      ? await _initFirebase()
      : await ApiMarketRepository.create(baseUrl: apiBaseUrl);
  final pushNotifications = useFirebase
      ? await PushNotificationService.initialize(
          onNotificationTap: () {
            navigatorKey.currentState?.push(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationsScreen(),
              ),
            );
          },
        )
      : null;
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(repo, pushNotifications: pushNotifications),
      child: MarketplaceApp(navigatorKey: navigatorKey),
    ),
  );
}

Future<MarketRepository> _initFirebase() async {
  await Firebase.initializeApp();
  if (!kIsWeb) {
    await FirebaseAppCheck.instance.activate(
      androidProvider:
          kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
      appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
    );
  }
  return FirebaseMarketRepository();
}
