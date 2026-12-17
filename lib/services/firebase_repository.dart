import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/services/market_repository.dart';

/// Firebase backend.
/// Collections: users (+ saved subcollection), listings, orders, conversations
/// (+ messages subcollection), reports, notifications. Photos go to Storage at
/// listings/{id}/... Admin access comes from users/{uid}.isAdmin (see README rules).
class FirebaseMarketRepository implements MarketRepository {
  FirebaseMarketRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? db,
    FirebaseStorage? storage,
    FirebaseFunctions? functions,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseFunctions _functions;
  AppUser? _current;

  CollectionReference<Map<String, dynamic>> get _listings =>
      _db.collection('listings');
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');

  AppUser _requireUser() {
    final u = _current;
    if (u == null) throw StateError('Not signed in');
    return u;
  }

  Future<AppUser> _loadUser(User u) async {
    final doc = await _users.doc(u.uid).get();
    final private =
        await _users.doc(u.uid).collection('private').doc('profile').get();
    final token = await u.getIdTokenResult();
    final data = {
      ...?doc.data(),
      ...?private.data(),
      'email': private.data()?['email'] ?? u.email ?? '',
      'name': doc.data()?['name'] ?? u.displayName ?? 'User',
      'isAdmin': token.claims?['admin'] == true,
      'emailVerified': u.emailVerified,
    };
    return AppUser.fromMap(u.uid, data);
  }

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    final token = await user.getIdTokenResult();
    if (token.claims?['admin'] != true) {
      throw StateError('Administrator access is required');
    }
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> authChanges() =>
      _auth.authStateChanges().asyncMap((user) async {
        if (user == null) {
          _current = null;
          return null;
        }
        final loaded = await _loadUser(user);
        if (loaded.status == UserStatus.suspended) {
          await _auth.signOut();
          _current = null;
          return null;
        }
        _current = loaded;
        return loaded;
      });

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final loaded = await _loadUser(cred.user!);
    if (loaded.status == UserStatus.suspended) {
      await _auth.signOut();
      throw Exception('This account is suspended.');
    }
    _current = loaded;
    return loaded;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final u = cred.user!;
    await u.updateDisplayName(name);
    final user = AppUser(
      id: u.uid,
      name: name,
      email: email,
      location: 'Nairobi',
      memberSince: DateTime.now().year,
      rating: 0,
      joinedAt: DateTime.now(),
      emailVerified: false,
    );
    await _users.doc(u.uid).set(user.toMap());
    await _users
        .doc(u.uid)
        .collection('private')
        .doc('profile')
        .set(user.toPrivateMap());
    await u.sendEmailVerification();
    _current = user;
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.sendEmailVerification();
  }

  @override
  Future<AppUser> refreshCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.reload();
    final refreshed = _auth.currentUser;
    if (refreshed == null) throw StateError('Your session has expired');
    _current = await _loadUser(refreshed);
    return _current!;
  }

  @override
  Future<void> signOut() async {
    final uid = _auth.currentUser?.uid;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (uid != null && token != null) {
        await _users.doc(uid).collection('pushTokens').doc(token).delete();
      }
    } finally {
      _current = null;
      await _auth.signOut();
    }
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
    await _users.doc(me.id).update({
      'name': updated.name,
      'nameLower': updated.name.toLowerCase(),
      'location': updated.location,
    });
    await _users
        .doc(me.id)
        .collection('private')
        .doc('profile')
        .set({'email': me.email, 'phone': updated.phone});
    if (name != null) await _auth.currentUser?.updateDisplayName(name);
    _current = updated;
    return updated;
  }

  // ---- customer listings ----

  Future<List<String>> _uploadPhotos(
    String listingId,
    List<String> paths,
  ) async {
    final urls = <String>[];
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      if (path.startsWith('http')) {
        urls.add(path); // already uploaded (editing an existing listing)
        continue;
      }
      final ref = _storage.ref(
        'listings/$listingId/${DateTime.now().microsecondsSinceEpoch}_$i.jpg',
      );
      if (path.startsWith('data:image/')) {
        final separator = path.indexOf(',');
        if (separator == -1) throw StateError('Invalid image data');
        final bytes = base64Decode(path.substring(separator + 1));
        final contentType =
            path.substring('data:'.length, separator).split(';').first;
        await ref.putData(bytes, SettableMetadata(contentType: contentType));
      } else if (kIsWeb) {
        throw StateError('Select the photo again before uploading it.');
      } else {
        await ref.putFile(
            File(path), SettableMetadata(contentType: 'image/jpeg'));
      }
      urls.add(await ref.getDownloadURL());
    }
    return urls;
  }

  @override
  Future<List<Listing>> fetchListings(ListingFilter filter) async {
    Query<Map<String, dynamic>> query = _listings
        .where('status', isEqualTo: ListingStatus.approved.name)
        .orderBy('createdAt', descending: true)
        .limit(50);
    if (filter.category != null) {
      query = query.where('category', isEqualTo: filter.category);
    }
    final snap = await query.get();
    final all = snap.docs.map((d) => Listing.fromMap(d.id, d.data())).toList();
    return filter.apply(all);
  }

  @override
  Future<List<Listing>> myListings() async {
    final me = _requireUser();
    final snap = await _listings
        .where('sellerId', isEqualTo: me.id)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final list = snap.docs.map((d) => Listing.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Listing> createListing(ListingDraft draft) async {
    final seller = _requireUser();
    final current = _auth.currentUser;
    if (current == null || !current.emailVerified) {
      throw StateError('Verify your email address before posting a listing.');
    }
    final doc = _listings.doc();
    final listing = draft.toListing(
      id: doc.id,
      seller: seller,
      images: const [],
      createdAt: DateTime.now(),
    );
    await doc.set({
      ...listing.toMap(),
      'status': ListingStatus.pending.name,
      'flags': <String>[],
    });
    try {
      final urls = await _uploadPhotos(doc.id, draft.imagePaths);
      await doc.update({'images': urls});
      return Listing.fromMap(doc.id, {
        ...listing.toMap(),
        'images': urls,
        'status': ListingStatus.pending.name,
        'flags': <String>[],
      });
    } catch (_) {
      await doc.delete();
      rethrow;
    }
  }

  @override
  Future<Listing> updateListing(Listing listing, ListingDraft draft) async {
    final seller = _requireUser();
    final urls = await _uploadPhotos(listing.id, draft.imagePaths);
    final updated = draft.toListing(
      id: listing.id,
      seller: seller,
      images: urls,
      createdAt: listing.createdAt,
    );
    await _listings.doc(listing.id).update({
      'title': updated.title,
      'price': updated.price,
      'location': updated.location,
      'category': updated.category,
      'description': updated.description,
      'condition': updated.condition,
      'images': urls,
      'details': updated.details,
    });
    return updated;
  }

  @override
  Future<void> deleteListing(String id) async {
    await _listings.doc(id).delete();
    await _users.doc(_requireUser().id).collection('saved').doc(id).delete();
  }

  @override
  Future<void> reportListing(Listing listing, String reason) async {
    await _functions.httpsCallable('createReport').call({
      'listingId': listing.id,
      'reason': reason,
    });
  }

  @override
  Future<List<Listing>> savedListings() async {
    final me = _requireUser();
    final saved = await _users.doc(me.id).collection('saved').get();
    final out = <Listing>[];
    for (final d in saved.docs) {
      final doc = await _listings.doc(d.id).get();
      if (doc.exists && doc.data() != null) {
        final l = Listing.fromMap(doc.id, doc.data()!);
        if (l.isLive) out.add(l);
      }
    }
    return out;
  }

  @override
  Future<void> setSaved(String listingId, bool saved) async {
    final me = _requireUser();
    final ref = _users.doc(me.id).collection('saved').doc(listingId);
    if (saved) {
      await ref.set({'savedAt': DateTime.now().millisecondsSinceEpoch});
    } else {
      await ref.delete();
    }
  }

  // ---- orders ----

  @override
  Future<Order> placeOrder(List<Listing> items) async {
    if (items.isEmpty) throw StateError('Your cart is empty');
    final result = await _functions.httpsCallable('createOrder').call({
      'items': items
          .map((item) => {'listingId': item.id, 'price': item.price})
          .toList(),
    });
    return Order.fromMap(
      result.data['id'] as String,
      Map<String, dynamic>.from(result.data as Map),
    );
  }

  @override
  Future<List<Order>> fetchOrders() async {
    final buyer = _requireUser();
    final snap = await _db
        .collection('orders')
        .where('buyerId', isEqualTo: buyer.id)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final list = snap.docs.map((d) => Order.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ---- chats and offers ----

  @override
  Future<String> openConversation(Listing listing) async {
    final buyer = _requireUser();
    final id = '${listing.id}_${buyer.id}';
    final reference = _db.collection('conversations').doc(id);
    final existing = await reference.get();
    if (existing.exists) return id;
    await reference.set({
      'listingId': listing.id,
      'listingTitle': listing.title,
      'listingImage': listing.cover,
      'sellerId': listing.sellerId,
      'sellerName': listing.sellerName,
      'buyerId': buyer.id,
      'buyerName': buyer.name,
      'participants': [listing.sellerId, buyer.id],
      'lastMessage': '',
      'lastAt': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
    return id;
  }

  @override
  Future<List<ChatConversation>> conversations() async {
    final me = _requireUser();
    final snap = await _db
        .collection('conversations')
        .where('participants', arrayContains: me.id)
        .orderBy('lastAt', descending: true)
        .limit(50)
        .get();
    final list = snap.docs
        .map((d) => ChatConversation.fromMap(d.id, d.data(), myId: me.id))
        .toList();
    list.sort((a, b) => b.lastAt.compareTo(a.lastAt));
    return list;
  }

  @override
  Stream<List<ChatMessage>> messages(String conversationId) => _db
      .collection('conversations')
      .doc(conversationId)
      .collection('messages')
      .orderBy('sentAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (s) => s.docs.reversed
            .map((d) => ChatMessage.fromMap(d.id, d.data()))
            .toList(),
      );

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    _requireUser();
    await _functions.httpsCallable('sendMessage').call({
      'conversationId': conversationId,
      'text': text,
    });
  }

  @override
  Future<void> sendOffer(String conversationId, int amount, String note) async {
    _requireUser();
    await _functions.httpsCallable('sendMessage').call({
      'conversationId': conversationId,
      'text': 'Offer: ${formatKsh(amount)}',
      'offerAmount': amount,
      'offerNote': note,
    });
  }

  // ---- notifications ----

  @override
  Future<List<AppNotification>> notifications() async {
    final me = _requireUser();
    final snap = await _notifications
        .where('userId', isEqualTo: me.id)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();
    final list =
        snap.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> markAllNotificationsRead() async {
    final me = _requireUser();
    final snap = await _notifications
        .where('userId', isEqualTo: me.id)
        .where('unread', isEqualTo: true)
        .limit(400)
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'unread': false});
    }
    await batch.commit();
  }

  @override
  Future<void> registerPushToken(String token) async {
    final me = _requireUser();
    await _users.doc(me.id).collection('pushTokens').doc(token).set({
      'createdAt': FieldValue.serverTimestamp(),
      'platform': defaultTargetPlatform.name,
    });
  }

  @override
  Future<void> unregisterPushToken(String token) async {
    final me = _requireUser();
    await _users.doc(me.id).collection('pushTokens').doc(token).delete();
  }

  // ---- admin ----

  @override
  Future<AdminStats> adminStats() async {
    await _requireAdmin();
    final result = await _functions.httpsCallable('adminStats').call();
    final data = Map<String, dynamic>.from(result.data as Map);
    return AdminStats(
      activeListings: (data['activeListings'] as num? ?? 0).toInt(),
      newToday: (data['newToday'] as num? ?? 0).toInt(),
      registeredUsers: (data['registeredUsers'] as num? ?? 0).toInt(),
      openReports: (data['openReports'] as num? ?? 0).toInt(),
      weekly: (data['weekly'] as List<dynamic>? ?? const [])
          .map((value) => (value as num).toInt())
          .toList(),
    );
  }

  @override
  Future<List<Listing>> moderationQueue(ListingStatus status) async {
    await _requireAdmin();
    final snap = await _listings
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final list = snap.docs.map((d) => Listing.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> setListingStatus(String id, ListingStatus status) async {
    await _requireAdmin();
    await _listings.doc(id).update({'status': status.name});
  }

  @override
  Future<List<AppUser>> adminUsers({
    UserStatus? status,
    String query = '',
  }) async {
    await _requireAdmin();
    final search = query.trim().toLowerCase();
    Query<Map<String, dynamic>> users = _users;
    if (status != null) {
      users = users.where('status', isEqualTo: status.name);
    }
    users = users.orderBy('nameLower');
    if (search.isNotEmpty) {
      users = users.startAt([search]).endAt(['$search\uf8ff']);
    }
    final snap = await users.limit(50).get();
    final list = snap.docs
        .map((d) => AppUser.fromMap(d.id, d.data()))
        .where((u) => status == null || u.status == status)
        .toList();
    return list;
  }

  @override
  Future<int> listingCountFor(String userId) async {
    await _requireAdmin();
    final count = await _listings
        .where('sellerId', isEqualTo: userId)
        .where('status', isNotEqualTo: ListingStatus.rejected.name)
        .count()
        .get();
    return count.count ?? 0;
  }

  @override
  Future<void> setUserStatus(String uid, UserStatus status) async {
    await _requireAdmin();
    await _users.doc(uid).update({'status': status.name});
  }

  @override
  Future<List<AdminReport>> adminReports({required bool resolved}) async {
    await _requireAdmin();
    final snap = await _reports
        .where('resolved', isEqualTo: resolved)
        .orderBy('createdAt', descending: true)
        .limit(200)
        .get();
    final byListing =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final d in snap.docs) {
      final id = d.data()['listingId'] as String? ?? '';
      byListing.putIfAbsent(id, () => []).add(d);
    }
    final rows = <AdminReport>[];
    for (final entry in byListing.entries) {
      final docs = entry.value
        ..sort(
          (a, b) => (b.data()['createdAt'] as num? ?? 0).compareTo(
            a.data()['createdAt'] as num? ?? 0,
          ),
        );
      final first = docs.first.data();
      rows.add(
        AdminReport(
          listingId: entry.key,
          listingTitle: first['listingTitle'] as String? ?? '',
          listingImage: first['listingImage'] as String? ?? '',
          reason: first['reason'] as String? ?? 'Other',
          reporterName: first['reporterName'] as String? ?? '',
          count: docs.length,
          latest: DateTime.fromMillisecondsSinceEpoch(
            (first['createdAt'] as num? ?? 0).toInt(),
          ),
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
    await _requireAdmin();
    final snap = await _reports
        .where('listingId', isEqualTo: listingId)
        .where('resolved', isEqualTo: false)
        .limit(400)
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'resolved': true});
    }
    if (removeListing) {
      batch.update(_listings.doc(listingId), {
        'status': ListingStatus.rejected.name,
      });
    }
    await batch.commit();
  }
}
