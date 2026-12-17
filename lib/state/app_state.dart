import 'dart:async';

import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/services/market_repository.dart';
import 'package:marketplace_app/services/push_notification_service.dart';

/// App-wide state: signed-in user, theme, cart and saved items.
class AppState extends ChangeNotifier {
  AppState(this.repo, {PushNotificationService? pushNotifications})
      : _pushNotifications = pushNotifications {
    _pushNotifications?.addListener(_onPushChanged);
    _pushTokenSub = _pushNotifications?.onTokenRefresh.listen(_onPushToken);
    _sub = repo.authChanges().listen((u) {
      user = u;
      if (u == null) {
        cart.clear();
        saved.clear();
      } else {
        refreshSaved();
        unawaited(_syncPushToken(u));
      }
      ready = true;
      notifyListeners();
    });
  }

  final MarketRepository repo;
  StreamSubscription<AppUser?>? _sub;
  StreamSubscription<String>? _pushTokenSub;
  final PushNotificationService? _pushNotifications;

  AppUser? user;
  bool ready = false;
  ThemeMode themeMode = ThemeMode.system; // "Automatic" in the design
  final List<Listing> cart = [];
  final Set<String> saved = {};

  PushNotificationService? get pushNotifications => _pushNotifications;

  void _onPushChanged() {
    notifyListeners();
    final current = user;
    if (_pushNotifications?.enabled == true && current != null) {
      unawaited(_syncPushToken(current));
    }
  }

  void _onPushToken(String token) {
    if (user != null && _pushNotifications?.enabled == true) {
      unawaited(repo.registerPushToken(token));
    }
  }

  Future<void> _syncPushToken(AppUser u) async {
    if (_pushNotifications?.enabled != true) return;
    final token = await _pushNotifications!.token;
    if (token != null && user?.id == u.id) {
      await repo.registerPushToken(token);
    }
  }

  int get cartCount => cart.length;
  int get cartTotal => cart.fold(0, (sum, l) => sum + l.price);

  Future<AppUser> refreshUser() async {
    final refreshed = await repo.refreshCurrentUser();
    user = refreshed;
    notifyListeners();
    return refreshed;
  }

  bool inCart(Listing l) => cart.any((c) => c.id == l.id);
  bool isSaved(String id) => saved.contains(id);

  Future<void> refreshSaved() async {
    final items = await repo.savedListings();
    saved
      ..clear()
      ..addAll(items.map((l) => l.id));
    notifyListeners();
  }

  Future<void> toggleSaved(Listing l) async {
    final nowSaved = !saved.contains(l.id);
    if (nowSaved) {
      saved.add(l.id);
    } else {
      saved.remove(l.id);
    }
    notifyListeners();
    await repo.setSaved(l.id, nowSaved);
  }

  void addToCart(Listing l) {
    if (inCart(l)) return;
    cart.add(l);
    notifyListeners();
  }

  void removeFromCart(Listing l) {
    cart.removeWhere((c) => c.id == l.id);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  void setUser(AppUser u) {
    user = u;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  @override
  void dispose() {
    _pushNotifications?.removeListener(_onPushChanged);
    _pushTokenSub?.cancel();
    _pushNotifications?.dispose();
    _sub?.cancel();
    super.dispose();
  }
}
