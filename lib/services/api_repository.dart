import 'dart:async';
import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/services/market_repository.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiMarketRepository implements MarketRepository {
  ApiMarketRepository({
    required String baseUrl,
    FlutterSecureStorage? storage,
    http.Client? client,
  })  : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
        _storage = storage ?? const FlutterSecureStorage(),
        _client = client ?? http.Client();

  final String _baseUrl;
  final FlutterSecureStorage _storage;
  final http.Client _client;
  final StreamController<AppUser?> _auth = StreamController.broadcast();

  AppUser? _current;
  String? _accessToken;
  String? _refreshToken;

  static Future<ApiMarketRepository> create({
    required String baseUrl,
    FlutterSecureStorage? storage,
    http.Client? client,
  }) async {
    final repository = ApiMarketRepository(
      baseUrl: baseUrl,
      storage: storage,
      client: client,
    );
    await repository._restoreSession();
    return repository;
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> authChanges() async* {
    yield _current;
    yield* _auth.stream;
  }

  Future<void> _restoreSession() async {
    _accessToken = await _storage.read(key: 'api_access_token');
    _refreshToken = await _storage.read(key: 'api_refresh_token');
    if (_accessToken == null || _refreshToken == null) return;
    try {
      await refreshCurrentUser();
    } catch (_) {
      await _clearSession();
    }
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    _accessToken = data['accessToken'] as String?;
    _refreshToken = data['refreshToken'] as String?;
    if (_accessToken == null || _refreshToken == null) {
      throw ApiException('The server returned an invalid session.');
    }
    await _storage.write(key: 'api_access_token', value: _accessToken);
    await _storage.write(key: 'api_refresh_token', value: _refreshToken);
  }

  Future<void> _clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _current = null;
    await _storage.delete(key: 'api_access_token');
    await _storage.delete(key: 'api_refresh_token');
    _auth.add(null);
  }

  void _setUser(Map<String, dynamic> data) {
    _current = AppUser.fromMap(
      data['id'].toString(),
      {...data, 'isAdmin': data['role'] == 'admin'},
    );
    _auth.add(_current);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
    bool retry = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (auth) {
      final token = _accessToken;
      if (token == null) throw ApiException('Not signed in.');
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await _client.send(
      http.Request(method, Uri.parse('$_baseUrl$path'))
        ..headers.addAll(headers)
        ..body = body == null ? '' : jsonEncode(body),
    ).then(http.Response.fromStream);

    if (response.statusCode == 401 && auth && retry) {
      await _refresh();
      return _request(method, path, body: body, auth: auth, retry: false);
    }
    return _decode(response);
  }

  Future<void> _refresh() async {
    final refresh = _refreshToken;
    if (refresh == null) {
      await _clearSession();
      throw ApiException('Your session expired. Sign in again.', code: 'unauthorized');
    }
    final response = await _client.post(
      Uri.parse('$_baseUrl/auth/refresh'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refreshToken': refresh}),
    );
    if (response.statusCode >= 400) {
      await _clearSession();
      throw ApiException('Your session expired. Sign in again.', code: 'unauthorized');
    }
    await _saveSession(_decode(response));
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return {};
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw ApiException('The server returned an invalid response.');
      }
      return decoded;
    }
    Map<String, dynamic> payload = {};
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      payload = {};
    }
    final error = payload['error'] as Map<String, dynamic>?;
    throw ApiException(
      error?['message'] as String? ?? 'The request failed.',
      code: error?['code'] as String?,
      statusCode: response.statusCode,
    );
  }

  Future<Map<String, dynamic>> _multipart(
    String path,
    Map<String, String> fields,
    List<XFile> files,
  ) async {
    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'));
    request.headers['Authorization'] = 'Bearer $_accessToken';
    request.fields.addAll(fields);
    for (final file in files) {
      request.files.add(http.MultipartFile.fromBytes(
        'photos',
        await file.readAsBytes(),
        filename: file.name,
      ));
    }
    final response = await http.Response.fromStream(await _client.send(request));
    return _decode(response);
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/auth/login',
      auth: false,
      body: {'email': email, 'password': password},
    );
    await _saveSession(data);
    _setUser(data['user'] as Map<String, dynamic>);
    return _current!;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/auth/signup',
      auth: false,
      body: {'name': name, 'email': email, 'password': password},
    );
    await _saveSession(data);
    _setUser(data['user'] as Map<String, dynamic>);
    return _current!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _request(
      'POST',
      '/auth/password/forgot',
      auth: false,
      body: {'email': email},
    );
  }

  @override
  Future<void> sendEmailVerification() async {
    await _request('POST', '/auth/email/resend');
  }

  @override
  Future<AppUser> refreshCurrentUser() async {
    final data = await _request('GET', '/me');
    _setUser(data);
    return _current!;
  }

  @override
  Future<void> signOut() async {
    try {
      final refresh = _refreshToken;
      if (refresh != null) {
        await _request(
          'POST',
          '/auth/logout',
          auth: false,
          body: {'refreshToken': refresh},
        );
      }
    } finally {
      await _clearSession();
    }
  }

  @override
  Future<AppUser> updateProfile({
    String? name,
    String? location,
    String? phone,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (location != null) body['location'] = location;
    if (phone != null) body['phone'] = phone;
    final data = await _request('PATCH', '/me', body: body);
    _setUser(data);
    return _current!;
  }

  @override
  Future<List<Listing>> fetchListings(ListingFilter filter) async {
    final query = <String, String>{
      'sort': filter.sort.name,
      'page': '1',
      'limit': '50',
      'minPrice': filter.minPrice.toString(),
      'maxPrice': filter.maxPrice.toString(),
      'condition': filter.condition,
    };
    if (filter.category != null) query['category'] = filter.category!;
    if (filter.query.trim().isNotEmpty) query['q'] = filter.query.trim();
    if (filter.district != null) query['district'] = filter.district!;
    final uri = Uri.parse('$_baseUrl/listings').replace(queryParameters: query);
    final response = await _client.get(uri);
    final data = _decode(response);
    return (data['items'] as List<dynamic>)
        .map((item) => Listing.fromMap(
              (item as Map<String, dynamic>)['id'].toString(),
              item,
            ))
        .toList();
  }

  @override
  Future<List<Listing>> myListings() async {
    final data = await _request('GET', '/me/listings');
    return _listingList(data);
  }

  @override
  Future<Listing> createListing(ListingDraft draft) async {
    final files = draft.imagePaths
        .where((path) => !path.startsWith('http'))
        .map(XFile.new)
        .toList();
    final data = await _multipart('/listings', {
      'title': draft.title,
      'price': draft.price.toString(),
      'category': draft.category,
      'location': draft.location,
      'condition': draft.condition,
      'description': draft.description,
    }, files);
    return Listing.fromMap(data['id'].toString(), data);
  }

  @override
  Future<Listing> updateListing(Listing listing, ListingDraft draft) async {
    final data = await _request('PATCH', '/listings/${listing.id}', body: {
      'title': draft.title,
      'price': draft.price,
      'category': draft.category,
      'location': draft.location,
      'condition': draft.condition,
      'description': draft.description,
    });
    return Listing.fromMap(data['id'].toString(), data);
  }

  @override
  Future<void> deleteListing(String id) async {
    await _request('DELETE', '/listings/$id');
  }

  @override
  Future<void> reportListing(Listing listing, String reason) async {
    await _request('POST', '/listings/${listing.id}/report',
        body: {'reason': reason});
  }

  @override
  Future<List<Listing>> savedListings() async {
    final data = await _request('GET', '/me/saved');
    return _listingList(data);
  }

  @override
  Future<void> setSaved(String listingId, bool saved) async {
    await _request(saved ? 'POST' : 'DELETE', '/listings/$listingId/save');
  }

  @override
  Future<Order> placeOrder(List<Listing> items) async {
    final data = await _request('POST', '/orders', body: {
      'listingIds': items.map((item) => int.parse(item.id)).toList(),
      'paymentMethod': 'cash_on_meetup',
    });
    return Order.fromMap(data['id'].toString(), data);
  }

  @override
  Future<List<Order>> fetchOrders() async {
    final data = await _request('GET', '/orders');
    return (data['items'] as List<dynamic>)
        .map((item) => Order.fromMap(
              (item as Map<String, dynamic>)['id'].toString(),
              item,
            ))
        .toList();
  }

  @override
  Future<String> openConversation(Listing listing) async {
    final data = await _request('POST', '/conversations',
        body: {'listingId': int.parse(listing.id)});
    return data['id'] as String;
  }

  @override
  Future<List<ChatConversation>> conversations() async {
    final data = await _request('GET', '/conversations');
    return (data['items'] as List<dynamic>).map((item) {
      final map = item as Map<String, dynamic>;
      return ChatConversation(
        id: map['id'].toString(),
        listingId: map['listingId'].toString(),
        listingTitle: map['listingTitle'] as String? ?? '',
        listingImage: map['listingImage'] as String? ?? '',
        otherName: map['otherName'] as String? ?? 'User',
        lastMessage: map['lastMessage'] as String? ?? '',
        lastAt: DateTime.fromMillisecondsSinceEpoch(
          (map['lastAt'] as num? ?? 0).toInt(),
        ),
      );
    }).toList();
  }

  Future<List<ChatMessage>> _fetchMessages(String conversationId) async {
    final data = await _request(
      'GET',
      '/conversations/$conversationId/messages?limit=50',
    );
    return (data['items'] as List<dynamic>)
        .map((item) => ChatMessage.fromMap(
              (item as Map<String, dynamic>)['id'].toString(),
              item,
            ))
        .toList();
  }

  @override
  Stream<List<ChatMessage>> messages(String conversationId) async* {
    yield await _fetchMessages(conversationId);
    yield* Stream.periodic(const Duration(seconds: 5))
        .asyncMap((_) => _fetchMessages(conversationId));
  }

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    await _request(
      'POST',
      '/conversations/$conversationId/messages',
      body: {'text': text},
    );
  }

  @override
  Future<void> sendOffer(
    String conversationId,
    int amount,
    String note,
  ) async {
    await _request(
      'POST',
      '/conversations/$conversationId/offers',
      body: {'amount': amount, 'note': note},
    );
  }

  @override
  Future<List<AppNotification>> notifications() async {
    final data = await _request('GET', '/notifications');
    return (data['items'] as List<dynamic>)
        .map((item) => AppNotification.fromMap(
              (item as Map<String, dynamic>)['id'].toString(),
              item,
            ))
        .toList();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    await _request('POST', '/notifications/read-all');
  }

  @override
  Future<void> registerPushToken(String token) async {
    await _request('PUT', '/me/push-token', body: {
      'token': token,
      'platform': _platform,
    });
  }

  @override
  Future<void> unregisterPushToken(String token) async {
    await _request('DELETE', '/me/push-token', body: {'token': token});
  }

  @override
  Future<AdminStats> adminStats() async {
    final data = await _request('GET', '/admin/stats');
    return AdminStats(
      activeListings: (data['activeListings'] as num).toInt(),
      newToday: (data['newToday'] as num).toInt(),
      registeredUsers: (data['registeredUsers'] as num).toInt(),
      openReports: (data['openReports'] as num).toInt(),
      weekly: (data['weekly'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
    );
  }

  @override
  Future<List<Listing>> moderationQueue(ListingStatus status) async {
    final data = await _request(
      'GET',
      '/admin/listings?status=${status.name}',
    );
    return _listingList(data);
  }

  @override
  Future<void> setListingStatus(String id, ListingStatus status) async {
    await _request(
      'PATCH',
      '/admin/listings/$id',
      body: {'status': status.name},
    );
  }

  @override
  Future<List<AppUser>> adminUsers({
    UserStatus? status,
    String query = '',
  }) async {
    final params = <String, String>{};
    if (status != null) params['status'] = status.name;
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    final uri = Uri(path: '/admin/users', queryParameters: params);
    final data = await _request('GET', uri.toString());
    return (data['items'] as List<dynamic>)
        .map((item) => AppUser.fromMap(
              (item as Map<String, dynamic>)['id'].toString(),
              {...item, 'isAdmin': item['role'] == 'admin'},
            ))
        .toList();
  }

  @override
  Future<int> listingCountFor(String userId) async {
    final data = await _request('GET', '/admin/users');
    for (final item in data['items'] as List<dynamic>) {
      final user = item as Map<String, dynamic>;
      if (user['id'].toString() == userId) {
        return (user['listings'] as num? ?? 0).toInt();
      }
    }
    return 0;
  }

  @override
  Future<void> setUserStatus(String uid, UserStatus status) async {
    await _request(
      'PATCH',
      '/admin/users/$uid',
      body: {'status': status.name},
    );
  }

  @override
  Future<List<AdminReport>> adminReports({required bool resolved}) async {
    final data = await _request(
      'GET',
      '/admin/reports?resolved=$resolved',
    );
    return (data['items'] as List<dynamic>).map((item) {
      final map = item as Map<String, dynamic>;
      return AdminReport(
        listingId: map['listingId'].toString(),
        listingTitle: map['listingTitle'] as String? ?? '',
        listingImage: map['listingImage'] as String? ?? '',
        reason: map['reason'] as String? ?? '',
        reporterName: map['reporterName'] as String? ?? '',
        count: (map['count'] as num? ?? 0).toInt(),
        latest: DateTime.fromMillisecondsSinceEpoch(
          (map['latest'] as num? ?? 0).toInt(),
        ),
        resolved: map['resolved'] as bool? ?? resolved,
      );
    }).toList();
  }

  @override
  Future<void> resolveReport(
    String listingId, {
    required bool removeListing,
  }) async {
    await _request('POST', '/admin/reports/resolve', body: {
      'listingId': int.parse(listingId),
      'removeListing': removeListing,
    });
  }

  List<Listing> _listingList(Map<String, dynamic> data) =>
      (data['items'] as List<dynamic>)
          .map((item) => Listing.fromMap(
                (item as Map<String, dynamic>)['id'].toString(),
                item,
              ))
          .toList();

  String get _platform {
    if (kIsWeb) return 'other';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'other';
    }
  }
}
