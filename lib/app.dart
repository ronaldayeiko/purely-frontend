import 'package:flutter/material.dart';
import 'package:marketplace_app/screens/admin/admin_shell.dart';
import 'package:marketplace_app/screens/auth/welcome_screen.dart';
import 'package:marketplace_app/screens/main_shell.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/app_theme.dart';
import 'package:provider/provider.dart';

class MarketplaceApp extends StatelessWidget {
  const MarketplaceApp({super.key, this.navigatorKey});

  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppState, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Marketplace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      home: const _AuthGate(),
    );
  }
}

/// Signed out -> welcome. Admin -> admin console. Customer -> shop.
/// Routes pushed on top are cleared by popUntil(isFirst) on sign-in and sign-out.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = state.user;
    if (user == null) return const WelcomeScreen();
    return user.isAdmin ? const AdminShell() : const MainShell();
  }
}
