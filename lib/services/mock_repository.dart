import 'dart:async';

import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/services/market_repository.dart';

class _Thread {
  final List<ChatMessage> messages = [];
  final StreamController<List<ChatMessage>> updates =
      StreamController<List<ChatMessage>>.broadcast();
}

class _Report {
  _Report({
    required this.id,
    required this.listingId,
    required this.reason,
    required this.reporterName,
    required this.createdAt,
  });

  final String id;
  final String listingId;
  final String reason;
  final String reporterName;
  final DateTime createdAt;
  bool resolved = false;
}

/// In-memory backend seeded from the design. Emails starting with "admin" sign in
/// to the admin console; any other valid email signs in as a shopper.
/// Data resets when the app restarts.
class MockMarketRepository implements MarketRepository {
  MockMarketRepository() {
    final now = DateTime.now();
    DateTime daysAgo(int d) => now.subtract(Duration(days: d));

    _users.addAll({
      'u_me': AppUser(
        id: 'u_me',
        name: 'Ronald Ayeiko',
        email: 'ronald@example.com',
        phone: '0712 345 678',
        location: 'Nairobi',
        memberSince: 2024,
        rating: 4.9,
        joinedAt: DateTime(2024, 3, 1),
      ),
      'u_amina': AppUser(
        id: 'u_amina',
        name: 'Amina Mwangi',
        email: 'amina@example.com',
        phone: '0722 000 111',
        memberSince: 2022,
        rating: 4.9,
        joinedAt: DateTime(2023, 3, 1),
      ),
      'u_brian': AppUser(
        id: 'u_brian',
        name: 'Brian Otieno',
        email: 'brian@example.com',
        phone: '0733 000 222',
        memberSince: 2024,
        rating: 4.7,
        joinedAt: DateTime(2024, 1, 1),
      ),
      'u_grace': AppUser(
        id: 'u_grace',
        name: 'Grace Wanjiru',
        email: 'grace@example.com',
        phone: '0744 000 333',
        memberSince: 2023,
        rating: 4.8,
        joinedAt: DateTime(2023, 6, 1),
      ),
      'u_kevin': AppUser(
        id: 'u_kevin',
        name: 'Kevin Ochieng',
        email: 'kevin@example.com',
        phone: '0755 000 444',
        memberSince: 2022,
        rating: 4.2,
        status: UserStatus.flagged,
        joinedAt: DateTime(2022, 8, 1),
      ),
      'u_peter': AppUser(
        id: 'u_peter',
        name: 'Peter Kamau',
        email: 'peter@example.com',
        phone: '0766 000 555',
        memberSince: 2025,
        rating: 3.9,
        status: UserStatus.suspended,
        joinedAt: DateTime(2025, 11, 1),
      ),
      'u_fatuma': AppUser(
        id: 'u_fatuma',
        name: 'Fatuma Ali',
        email: 'fatuma@example.com',
        phone: '0777 000 666',
        memberSince: 2023,
        rating: 4.8,
        joinedAt: DateTime(2023, 6, 1),
      ),
    });

    _listings.addAll([
      // Live listings from the design.
      Listing(
        id: 'bike',
        title: 'Trek mountain bike',
        price: 38000,
        location: 'Westlands, Nairobi',
        category: 'Vehicles',
        description:
            'Trek Marlin 5 mountain bike with 21 gears. Lightly used and serviced last month. Collection from Westlands.',
        condition: 'Used, like new',
        images: const [
          'assets/images/hero-bike-light.jpg',
          'assets/images/bike.jpg',
        ],
        sellerId: 'u_amina',
        sellerName: 'Amina Mwangi',
        sellerPhone: '0722 000 111',
        sellerRating: 4.9,
        sellerSince: 2022,
        createdAt: daysAgo(2),
        details: const {'Brand': 'Trek', 'Gears': '21 speed'},
      ),
      Listing(
        id: 'laptop',
        title: 'MacBook Air M1',
        price: 65000,
        location: 'Kilimani, Nairobi',
        category: 'Phones',
        description:
            'MacBook Air with M1 chip, 8GB memory and 256GB storage. Battery health 91%.',
        condition: 'Used, like new',
        images: const ['assets/images/laptop.jpg', 'assets/images/laptop.jpg'],
        sellerId: 'u_brian',
        sellerName: 'Brian Otieno',
        sellerPhone: '0733 000 222',
        sellerRating: 4.7,
        sellerSince: 2024,
        createdAt: daysAgo(1),
        details: const {'Brand': 'Apple', 'Chip': 'M1'},
      ),
      Listing(
        id: 'sofa',
        title: 'Leather 3-seater sofa',
        price: 42000,
        location: 'Lavington, Nairobi',
        category: 'Furniture',
        description:
            'Brown leather three-seater sofa. Good condition with light wear on the arms.',
        condition: 'Used, good',
        images: const ['assets/images/sofa.jpg', 'assets/images/sofa.jpg'],
        sellerId: 'u_grace',
        sellerName: 'Grace Wanjiru',
        sellerPhone: '0744 000 333',
        sellerRating: 4.8,
        sellerSince: 2023,
        createdAt: daysAgo(3),
        details: const {'Material': 'Leather', 'Seats': '3'},
      ),
      Listing(
        id: 'sneakers',
        title: 'White sneakers, 42',
        price: 4500,
        location: 'Nyali, Mombasa',
        category: 'Fashion',
        description: 'White low-top sneakers, size 42. Worn twice.',
        condition: 'Used, good',
        images: const [
          'assets/images/sneakers.jpg',
          'assets/images/sneakers.jpg',
        ],
        sellerId: 'u_fatuma',
        sellerName: 'Fatuma Ali',
        sellerPhone: '0777 000 666',
        sellerRating: 4.8,
        sellerSince: 2023,
        createdAt: now.subtract(const Duration(hours: 5)),
        details: const {'Size': '42'},
      ),
      // The signed-in shopper's own listing.
      Listing(
        id: 'desk_me',
        title: 'Office desk, solid wood',
        price: 12000,
        location: 'Westlands, Nairobi',
        category: 'Furniture',
        description:
            'Solid wood office desk, 120cm wide. Two drawers, minor scratches on the top.',
        condition: 'Used, good',
        images: const ['assets/images/sofa.jpg', 'assets/images/sofa.jpg'],
        sellerId: 'u_me',
        sellerName: 'Ronald Ayeiko',
        sellerPhone: '0712 345 678',
        sellerRating: 4.9,
        sellerSince: 2024,
        createdAt: daysAgo(6),
        details: const {'Material': 'Wood'},
      ),
      // Pending items waiting in the admin review queue (from the design).
      Listing(
        id: 'bike_dup',
        title: 'Trek mountain bike',
        price: 38000,
        location: 'Westlands, Nairobi',
        category: 'Vehicles',
        description: 'Trek bike, 21 speed, same listing photos as before.',
        condition: 'Used, like new',
        images: const ['assets/images/bike.jpg', 'assets/images/bike.jpg'],
        sellerId: 'u_amina',
        sellerName: 'Amina Mwangi',
        sellerPhone: '0722 000 111',
        sellerRating: 4.9,
        sellerSince: 2022,
        createdAt: daysAgo(0),
        details: const {'Brand': 'Trek'},
        status: ListingStatus.pending,
        flags: const ['Duplicate photos'],
      ),
      Listing(
        id: 'laptop_low',
        title: 'MacBook Air M1',
        price: 65000,
        location: 'Kilimani, Nairobi',
        category: 'Phones',
        description: 'MacBook Air M1, 8GB, 256GB. Price is negotiable.',
        condition: 'Used, like new',
        images: const ['assets/images/laptop.jpg', 'assets/images/laptop.jpg'],
        sellerId: 'u_brian',
        sellerName: 'Brian Otieno',
        sellerPhone: '0733 000 222',
        sellerRating: 4.7,
        sellerSince: 2024,
        createdAt: daysAgo(0),
        details: const {'Brand': 'Apple'},
        status: ListingStatus.pending,
        flags: const ['Price looks too low'],
      ),
      Listing(
        id: 'sneakers_pending',
        title: 'White sneakers, 42',
        price: 4500,
        location: 'Nyali, Mombasa',
        category: 'Fashion',
        description: 'Sneakers.',
        condition: 'Used, good',
        images: const ['assets/images/sneakers.jpg'],
        sellerId: 'u_peter',
        sellerName: 'Peter Kamau',
        sellerPhone: '0766 000 555',
        sellerRating: 3.9,
        sellerSince: 2025,
        createdAt: daysAgo(0),
        details: const {'Size': '42'},
        status: ListingStatus.pending,
        flags: const ['Missing condition details'],
      ),
    ]);

    _reports.addAll([
      _Report(
        id: 'r1',
        listingId: 'sofa',
        reason: 'Suspected scam',
        reporterName: 'Brian Otieno',
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
      _Report(
        id: 'r2',
        listingId: 'sofa',
        reason: 'Suspected scam',
        reporterName: 'Kevin Ochieng',
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      _Report(
        id: 'r3',
        listingId: 'sofa',
        reason: 'Suspected scam',
        reporterName: 'Grace Wanjiru',
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
      _Report(
        id: 'r4',
        listingId: 'laptop',
        reason: 'Prohibited item',
        reporterName: 'Grace Wanjiru',
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      _Report(
        id: 'r5',
        listingId: 'bike',
        reason: 'Misleading photos',
        reporterName: 'Kevin Ochieng',
        createdAt: daysAgo(1),
      ),
      _Report(
        id: 'r6',
        listingId: 'bike',
        reason: 'Misleading photos',
        reporterName: 'Fatuma Ali',
        createdAt: daysAgo(1),
      ),
    ]);

    _saved.add('laptop');
    _notifications.addAll([
      AppNotification(
        id: 'n1',
        kind: NotifKind.offer,
        title: 'New offer: KSh 34,000',
        body: 'Brian Otieno offered on your Trek mountain bike.',
        createdAt: now.subtract(const Duration(minutes: 2)),
        unread: true,
      ),
      AppNotification(
        id: 'n2',
        kind: NotifKind.approved,
        title: 'Listing approved',
        body: 'White sneakers, 42 is now live in Nyali.',
        createdAt: now.subtract(const Duration(hours: 1)),
        unread: false,
      ),
      AppNotification(
        id: 'n3',
        kind: NotifKind.priceDrop,
        title: 'Price drop on a saved item',
        body: 'MacBook Air M1 is now KSh 60,000, down from KSh 65,000.',
        createdAt: daysAgo(1),
        unread: false,
      ),
      AppNotification(
        id: 'n4',
        kind: NotifKind.message,
        title: 'New message from Grace',
        body: 'Sure, Thursday at 3pm works.',
        createdAt: daysAgo(3),
        unread: false,
      ),
      AppNotification(
        id: 'n5',
        kind: NotifKind.verify,
        title: 'Verify your phone',
        body: 'Get a verified badge to build trust with buyers.',
        createdAt: daysAgo(2),
        unread: false,
      ),
    ]);
  }

  final Map<String, AppUser> _users = {};
  final List<Listing> _listings = [];
  final List<Order> _orders = [];
  final List<_Report> _reports = [];
  final List<AppNotification> _notifications = [];
  final Set<String> _saved = {};
  final Map<String, _Thread> _threads = {};
  final Map<String, ChatConversation> _conversations = {};
  final StreamController<AppUser?> _auth =
      StreamController<AppUser?>.broadcast();
  AppUser? _user;

  // Demo chart data for the admin overview (the Firebase backend computes real counts).
  static const _demoWeekly = [88, 102, 96, 116, 130, 153, 125];

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authChanges() async* {
    yield _user;
    yield* _auth.stream;
  }

  AppUser _requireUser() {
    final u = _user;
    if (u == null) throw StateError('Not signed in');
    return u;
  }

  bool _isSuspended(String userId) =>
      _users[userId]?.status == UserStatus.suspended;

  AppUser _session(AppUser base, {required bool admin}) => AppUser(
        id: base.id,
        name: base.name,
        email: base.email,
        phone: base.phone,
        location: base.location,
        memberSince: base.memberSince,
        rating: base.rating,
        status: base.status,
        isAdmin: admin,
        emailVerified: base.emailVerified,
        joinedAt: base.joinedAt,
      );

  AppUser _setSession(AppUser u) {
    _user = u;
    _users[u.id] = u;
    _auth.add(u);
    return u;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      throw Exception(
        'Enter a valid email and a password of at least 6 characters.',
      );
    }
    final base = _users['u_me']!;
    if (base.status == UserStatus.suspended) {
      throw Exception('This account is suspended.');
    }
    return _setSession(
      _session(base, admin: email.toLowerCase().startsWith('admin')),
    );
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (name.trim().isEmpty || !email.contains('@') || password.length < 6) {
      throw Exception(
        'Fill in every field. Password must be at least 6 characters.',
      );
    }
    final id = 'u_new_${DateTime.now().microsecondsSinceEpoch}';
    final user = AppUser(
      id: id,
      name: name.trim(),
      email: email,
      location: 'Nairobi',
      memberSince: DateTime.now().year,
      rating: 0,
      joinedAt: DateTime.now(),
    );
    _users[id] = user;
    return _setSession(user);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (!email.contains('@')) {
      throw ArgumentError('Enter a valid email address.');
    }
  }

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<AppUser> refreshCurrentUser() async => _requireUser();

  @override
  Future<void> signOut() async {
    _user = null;
    _auth.add(null);
  }

  @override
  Future<AppUser> updateProfile({
    String? name,
    String? location,
    String? phone,
  }) async {
    final me = _requireUser();
    final updated = AppUser(
      id: me.id,
      name: name ?? me.name,
      email: me.email,
      phone: phone ?? me.phone,
      location: location ?? me.location,
      memberSince: me.memberSince,
      rating: me.rating,
      status: me.status,
      isAdmin: me.isAdmin,
      joinedAt: me.joinedAt,
    );
    return _setSession(updated);
  }

  // ---- customer listings ----

  @override
  Future<List<Listing>> fetchListings(ListingFilter filter) async {
    final live = _listings.where((l) => l.isLive && !_isSuspended(l.sellerId));
    return filter.apply(live);
  }

  @override
  Future<List<Listing>> myListings() async {
    final me = _requireUser();
    return _listings.where((l) => l.sellerId == me.id).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Listing> createListing(ListingDraft draft) async {
    final me = _requireUser();
    final listing = draft.toListing(
      id: 'l${DateTime.now().microsecondsSinceEpoch}',
      seller: me,
      images: draft.imagePaths,
      createdAt: DateTime.now(),
    );
    _listings.insert(0, listing);
    return listing;
  }

  @override
  Future<Listing> updateListing(Listing listing, ListingDraft draft) async {
    final me = _requireUser();
    final updated = draft.toListing(
      id: listing.id,
      seller: me,
      images: draft.imagePaths,
      createdAt: listing.createdAt,
    );
    final i = _listings.indexWhere((l) => l.id == listing.id);
    if (i >= 0) _listings[i] = updated;
    return updated;
  }

  @override
  Future<void> deleteListing(String id) async {
    _listings.removeWhere((l) => l.id == id);
    _saved.remove(id);
  }

  @override
  Future<void> reportListing(Listing listing, String reason) async {
    final me = _requireUser();
    _reports.add(
      _Report(
        id: 'r${DateTime.now().microsecondsSinceEpoch}',
        listingId: listing.id,
        reason: reason,
        reporterName: me.name,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<Listing>> savedListings() async {
    return _listings.where((l) => _saved.contains(l.id) && l.isLive).toList();
  }

  @override
  Future<void> setSaved(String listingId, bool saved) async {
    if (saved) {
      _saved.add(listingId);
    } else {
      _saved.remove(listingId);
    }
  }

  // ---- orders ----

  @override
  Future<Order> placeOrder(List<Listing> items) async {
    final me = _requireUser();
    if (items.isEmpty) throw StateError('Your cart is empty');
    final order = Order(
      id: 'o${DateTime.now().microsecondsSinceEpoch}',
      buyerId: me.id,
      items: items.map(OrderItem.fromListing).toList(),
      total: items.fold(0, (sum, l) => sum + l.price),
      status: 'Awaiting seller',
      createdAt: DateTime.now(),
    );
    _orders.insert(0, order);
    return order;
  }

  @override
  Future<List<Order>> fetchOrders() async => List<Order>.of(_orders);

  // ---- chats and offers ----

  @override
  Future<String> openConversation(Listing listing) async {
    final me = _requireUser();
    final id = '${listing.id}_${me.id}';
    _threads.putIfAbsent(id, () => _Thread());
    _conversations.putIfAbsent(
      id,
      () => ChatConversation(
        id: id,
        listingId: listing.id,
        listingTitle: listing.title,
        listingImage: listing.cover,
        otherName: listing.sellerName,
        lastMessage: '',
        lastAt: DateTime.now(),
      ),
    );
    return id;
  }

  @override
  Future<List<ChatConversation>> conversations() async {
    return _conversations.values.toList()
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
  }

  void _append(String id, ChatMessage message, {required String preview}) {
    final thread = _threads[id];
    final convo = _conversations[id];
    if (thread == null || convo == null) return;
    thread.messages.add(message);
    thread.updates.add(List<ChatMessage>.unmodifiable(thread.messages));
    _conversations[id] = ChatConversation(
      id: convo.id,
      listingId: convo.listingId,
      listingTitle: convo.listingTitle,
      listingImage: convo.listingImage,
      otherName: convo.otherName,
      lastMessage: preview,
      lastAt: message.sentAt,
    );
  }

  /// Demo only: the seller answers a few seconds after each buyer message.
  void _autoReply(String id, String text) {
    final convo = _conversations[id];
    if (convo == null) return;
    Future<void>.delayed(const Duration(seconds: 2), () {
      final now = DateTime.now();
      _append(
        id,
        ChatMessage(
          id: 'r${now.microsecondsSinceEpoch}',
          senderId: _sellerIdOf(convo.listingId),
          text: text,
          sentAt: now,
        ),
        preview: text,
      );
    });
  }

  String _sellerIdOf(String listingId) => _listings
      .firstWhere((l) => l.id == listingId, orElse: () => _listings.first)
      .sellerId;

  @override
  Stream<List<ChatMessage>> messages(String conversationId) async* {
    final thread = _threads[conversationId];
    if (thread == null) {
      yield <ChatMessage>[];
      return;
    }
    yield List<ChatMessage>.unmodifiable(thread.messages);
    yield* thread.updates.stream;
  }

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    final me = _requireUser();
    final now = DateTime.now();
    _append(
      conversationId,
      ChatMessage(
        id: 'm${now.microsecondsSinceEpoch}',
        senderId: me.id,
        text: text,
        sentAt: now,
      ),
      preview: text,
    );
    _autoReply(
      conversationId,
      'Thanks for your message. Yes, it is still available.',
    );
  }

  @override
  Future<void> sendOffer(String conversationId, int amount, String note) async {
    final me = _requireUser();
    final now = DateTime.now();
    final label = 'Offer: ${formatKsh(amount)}';
    _append(
      conversationId,
      ChatMessage(
        id: 'o${now.microsecondsSinceEpoch}',
        senderId: me.id,
        text: label,
        sentAt: now,
        offerAmount: amount,
        offerNote: note,
      ),
      preview: label,
    );
    _autoReply(
      conversationId,
      'Thanks for the offer. I will get back to you shortly.',
    );
  }

  // ---- notifications ----

  @override
  Future<List<AppNotification>> notifications() async =>
      List<AppNotification>.of(_notifications)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> markAllNotificationsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      _notifications[i] = AppNotification(
        id: n.id,
        kind: n.kind,
        title: n.title,
        body: n.body,
        createdAt: n.createdAt,
        unread: false,
      );
    }
  }

  @override
  Future<void> registerPushToken(String token) async {}

  @override
  Future<void> unregisterPushToken(String token) async {}

  // ---- admin ----

  @override
  Future<AdminStats> adminStats() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return AdminStats(
      activeListings: _listings.where((l) => l.isLive).length,
      newToday:
          _listings.where((l) => !l.createdAt.isBefore(startOfDay)).length,
      registeredUsers: _users.length,
      openReports: _reports.where((r) => !r.resolved).length,
      weekly: _demoWeekly,
    );
  }

  @override
  Future<List<Listing>> moderationQueue(ListingStatus status) async {
    return _listings.where((l) => l.status == status).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> setListingStatus(String id, ListingStatus status) async {
    final i = _listings.indexWhere((l) => l.id == id);
    if (i < 0) return;
    final l = _listings[i];
    _listings[i] = Listing(
      id: l.id,
      title: l.title,
      price: l.price,
      location: l.location,
      category: l.category,
      description: l.description,
      condition: l.condition,
      images: l.images,
      sellerId: l.sellerId,
      sellerName: l.sellerName,
      sellerPhone: l.sellerPhone,
      sellerRating: l.sellerRating,
      sellerSince: l.sellerSince,
      createdAt: l.createdAt,
      details: l.details,
      status: status,
      flags: status == ListingStatus.approved ? const [] : l.flags,
    );
  }

  @override
  Future<List<AppUser>> adminUsers({
    UserStatus? status,
    String query = '',
  }) async {
    final q = query.trim().toLowerCase();
    return _users.values.where((u) {
      if (status != null && u.status != status) return false;
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) || u.phone.contains(q);
    }).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<int> listingCountFor(String userId) async => _listings
      .where((l) => l.sellerId == userId && l.status != ListingStatus.rejected)
      .length;

  @override
  Future<void> setUserStatus(String uid, UserStatus status) async {
    final u = _users[uid];
    if (u == null) return;
    final updated = u.copyWith(status: status);
    _users[uid] = updated;
    if (_user?.id == uid) _user = _session(updated, admin: _user!.isAdmin);
  }

  @override
  Future<List<AdminReport>> adminReports({required bool resolved}) async {
    final byListing = <String, List<_Report>>{};
    for (final r in _reports.where((r) => r.resolved == resolved)) {
      byListing.putIfAbsent(r.listingId, () => []).add(r);
    }
    final rows = <AdminReport>[];
    for (final entry in byListing.entries) {
      final listing = _listings.where((l) => l.id == entry.key);
      if (listing.isEmpty) continue;
      final l = listing.first;
      final reports = entry.value
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      rows.add(
        AdminReport(
          listingId: l.id,
          listingTitle: l.title,
          listingImage: l.cover,
          reason: reports.first.reason,
          reporterName: reports.first.reporterName,
          count: reports.length,
          latest: reports.first.createdAt,
          resolved: resolved,
        ),
      );
    }
    rows.sort((a, b) => b.latest.compareTo(a.latest));
    return rows;
  }

  @override
  Future<void> resolveReport(
    String listingId, {
    required bool removeListing,
  }) async {
    for (final r in _reports.where((r) => r.listingId == listingId)) {
      r.resolved = true;
    }
    if (removeListing) {
      await setListingStatus(listingId, ListingStatus.rejected);
    }
  }
}
