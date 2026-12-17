/// Plain data classes shared by the repositories and the UI.
library;

String initialsOf(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// 38000 -> "KSh 38,000"
String formatKsh(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return 'KSh $buffer';
}

/// "09:42" for today, otherwise "3 Dec".
String shortDate(DateTime d) {
  final now = DateTime.now();
  final sameDay =
      d.year == now.year && d.month == now.month && d.day == now.day;
  if (sameDay) {
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]}';
}

/// "Mar 2023"
String monthYear(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[d.month - 1]} ${d.year}';
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

enum UserStatus { verified, flagged, suspended }

enum ListingStatus { pending, approved, rejected }

enum ListingSort { newest, priceLow, priceHigh }

enum NotifKind { offer, message, approved, priceDrop, verify }

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.joinedAt,
    this.phone = '',
    this.location = 'Nairobi',
    this.memberSince = 2024,
    this.rating = 0,
    this.status = UserStatus.verified,
    this.isAdmin = false,
    this.emailVerified = true,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String location;
  final int memberSince;
  final double rating;
  final UserStatus status;
  final bool isAdmin;
  final bool emailVerified;
  final DateTime joinedAt;

  String get initials => initialsOf(name);
  String get district => location.split(',').first.trim();

  AppUser copyWith({
    String? name,
    String? location,
    String? phone,
    UserStatus? status,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        phone: phone ?? this.phone,
        location: location ?? this.location,
        memberSince: memberSince,
        rating: rating,
        status: status ?? this.status,
        isAdmin: isAdmin,
        emailVerified: emailVerified,
        joinedAt: joinedAt,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'nameLower': name.toLowerCase(),
        'location': location,
        'memberSince': memberSince,
        'rating': rating,
        'status': status.name,
        'joinedAt': joinedAt.millisecondsSinceEpoch,
      };

  Map<String, dynamic> toPrivateMap() => {'email': email, 'phone': phone};

  factory AppUser.fromMap(String id, Map<String, dynamic> m) => AppUser(
        id: id,
        name: m['name'] as String? ?? 'User',
        email: m['email'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        location: m['location'] as String? ?? 'Nairobi',
        memberSince: (m['memberSince'] as num? ?? 2024).toInt(),
        rating: (m['rating'] as num? ?? 0).toDouble(),
        status:
            _enumByName(UserStatus.values, m['status'], UserStatus.verified),
        isAdmin: m['isAdmin'] as bool? ?? false,
        emailVerified: m['emailVerified'] as bool? ?? true,
        joinedAt: DateTime.fromMillisecondsSinceEpoch(
          (m['joinedAt'] as num? ?? 0).toInt(),
        ),
      );
}

class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.price,
    required this.location,
    required this.category,
    required this.description,
    required this.condition,
    required this.images,
    required this.sellerId,
    required this.sellerName,
    required this.sellerRating,
    required this.sellerSince,
    required this.createdAt,
    this.sellerPhone = '',
    this.details = const {},
    this.status = ListingStatus.approved,
    this.flags = const [],
  });

  final String id;
  final String title;
  final int price;
  final String location; // "Westlands, Nairobi"
  final String category; // Phones | Furniture | Vehicles | Fashion
  final String description;
  final String condition; // New | Used, like new | Used, good
  final List<String> images; // asset path, https URL or local file path
  final String sellerId;
  final String sellerName;
  final String sellerPhone;
  final double sellerRating;
  final int sellerSince;
  final DateTime createdAt;
  final Map<String, String> details;
  final ListingStatus status;
  final List<String> flags;

  String get district => location.split(',').first.trim();
  String get cover => images.isEmpty ? '' : images.first;
  String get sellerInitials => initialsOf(sellerName);
  bool get isLive => status == ListingStatus.approved;

  String get listedAgo {
    final d = DateTime.now().difference(createdAt);
    if (d.inMinutes < 1) return 'Listed just now';
    if (d.inHours < 1) return 'Listed ${d.inMinutes} min ago';
    if (d.inHours < 24) return 'Listed ${d.inHours} hr ago';
    final days = d.inDays;
    return days == 1 ? 'Listed 1 day ago' : 'Listed $days days ago';
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'price': price,
        'location': location,
        'category': category,
        'description': description,
        'condition': condition,
        'images': images,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerRating': sellerRating,
        'sellerSince': sellerSince,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'details': details,
        'status': status.name,
        'flags': flags,
      };

  factory Listing.fromMap(String id, Map<String, dynamic> m) => Listing(
        id: id,
        title: m['title'] as String? ?? '',
        price: (m['price'] as num? ?? 0).toInt(),
        location: m['location'] as String? ?? 'Nairobi',
        category: m['category'] as String? ?? 'Phones',
        description: m['description'] as String? ?? '',
        condition: m['condition'] as String? ?? '',
        images: (m['images'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        sellerId: m['sellerId'] as String? ?? '',
        sellerName: m['sellerName'] as String? ?? 'Seller',
        sellerPhone: '',
        sellerRating: (m['sellerRating'] as num? ?? 0).toDouble(),
        sellerSince: (m['sellerSince'] as num? ?? 2024).toInt(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (m['createdAt'] as num? ?? 0).toInt(),
        ),
        details: (m['details'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, v.toString()),
        ),
        status: _enumByName(
          ListingStatus.values,
          m['status'],
          ListingStatus.approved,
        ),
        flags: (m['flags'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}

/// What the seller typed on the Sell screen. imagePaths can mix local files and
/// existing https URLs when editing a listing.
class ListingDraft {
  const ListingDraft({
    required this.title,
    required this.price,
    required this.category,
    required this.location,
    required this.condition,
    required this.description,
    required this.imagePaths,
  });

  final String title;
  final int price;
  final String category;
  final String location;
  final String condition;
  final String description;
  final List<String> imagePaths;

  /// Automatic checks. Any flag sends the listing to the admin review queue.
  List<String> get flags {
    final out = <String>[];
    if (price < 500) out.add('Price looks too low');
    if (description.trim().length < 15) out.add('Missing condition details');
    if (imagePaths.length < 2) out.add('Only one photo');
    return out;
  }

  Listing toListing({
    required String id,
    required AppUser seller,
    required List<String> images,
    required DateTime createdAt,
  }) {
    final f = flags;
    return Listing(
      id: id,
      title: title,
      price: price,
      location: location,
      category: category,
      description: description,
      condition: condition,
      images: images,
      sellerId: seller.id,
      sellerName: seller.name,
      sellerPhone: seller.phone,
      sellerRating: seller.rating,
      sellerSince: seller.memberSince,
      createdAt: createdAt,
      details: {'Category': category},
      status: f.isEmpty ? ListingStatus.approved : ListingStatus.pending,
      flags: f,
    );
  }
}

/// Filter and sort applied on Home, Search and Filters.
class ListingFilter {
  const ListingFilter({
    this.category,
    this.query = '',
    this.minPrice = 0,
    this.maxPrice = 100000,
    this.condition = 'Any',
    this.district,
    this.sort = ListingSort.newest,
  });

  final String? category; // null = all categories
  final String query;
  final int minPrice;
  final int maxPrice;
  final String condition; // Any | New | Used
  final String? district; // null = anywhere
  final ListingSort sort;

  ListingFilter copyWith({
    String? category,
    bool clearCategory = false,
    String? query,
    int? minPrice,
    int? maxPrice,
    String? condition,
    String? district,
    bool clearDistrict = false,
    ListingSort? sort,
  }) =>
      ListingFilter(
        category: clearCategory ? null : (category ?? this.category),
        query: query ?? this.query,
        minPrice: minPrice ?? this.minPrice,
        maxPrice: maxPrice ?? this.maxPrice,
        condition: condition ?? this.condition,
        district: clearDistrict ? null : (district ?? this.district),
        sort: sort ?? this.sort,
      );

  bool matches(Listing l) {
    if (category != null && l.category != category) return false;
    if (l.price < minPrice || l.price > maxPrice) return false;
    if (district != null && l.district != district) return false;
    if (condition == 'New' && l.condition != 'New') return false;
    if (condition == 'Used' && !l.condition.startsWith('Used')) return false;
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty &&
        !l.title.toLowerCase().contains(q) &&
        !l.description.toLowerCase().contains(q)) {
      return false;
    }
    return true;
  }

  List<Listing> apply(Iterable<Listing> items) {
    final out = items.where(matches).toList();
    switch (sort) {
      case ListingSort.newest:
        out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case ListingSort.priceLow:
        out.sort((a, b) => a.price.compareTo(b.price));
      case ListingSort.priceHigh:
        out.sort((a, b) => b.price.compareTo(a.price));
    }
    return out;
  }
}

class OrderItem {
  const OrderItem({
    required this.listingId,
    required this.title,
    required this.price,
    required this.image,
  });

  final String listingId;
  final String title;
  final int price;
  final String image;

  static OrderItem fromListing(Listing l) => OrderItem(
        listingId: l.id,
        title: l.title,
        price: l.price,
        image: l.cover,
      );

  Map<String, dynamic> toMap() => {
        'listingId': listingId,
        'title': title,
        'price': price,
        'image': image,
      };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        listingId: m['listingId'] as String? ?? '',
        title: m['title'] as String? ?? '',
        price: (m['price'] as num? ?? 0).toInt(),
        image: m['image'] as String? ?? '',
      );
}

class Order {
  const Order({
    required this.id,
    required this.buyerId,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String buyerId;
  final List<OrderItem> items;
  final int total;
  final String status;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'buyerId': buyerId,
        'items': items.map((i) => i.toMap()).toList(),
        'total': total,
        'status': status,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Order.fromMap(String id, Map<String, dynamic> m) => Order(
        id: id,
        buyerId: m['buyerId'] as String? ?? '',
        items: (m['items'] as List<dynamic>? ?? [])
            .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        total: (m['total'] as num? ?? 0).toInt(),
        status: m['status'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (m['createdAt'] as num? ?? 0).toInt(),
        ),
      );
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingImage,
    required this.otherName,
    required this.lastMessage,
    required this.lastAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String listingImage;
  final String otherName;
  final String lastMessage;
  final DateTime lastAt;

  factory ChatConversation.fromMap(
    String id,
    Map<String, dynamic> m, {
    required String myId,
  }) =>
      ChatConversation(
        id: id,
        listingId: m['listingId'] as String? ?? '',
        listingTitle: m['listingTitle'] as String? ?? '',
        listingImage: m['listingImage'] as String? ?? '',
        otherName: m['buyerId'] == myId
            ? (m['sellerName'] as String? ?? 'Seller')
            : (m['buyerName'] as String? ?? 'Buyer'),
        lastMessage: m['lastMessage'] as String? ?? '',
        lastAt: DateTime.fromMillisecondsSinceEpoch(
          (m['lastAt'] as num? ?? 0).toInt(),
        ),
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.offerAmount,
    this.offerNote = '',
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final int? offerAmount; // non-null for offer messages
  final String offerNote;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> m) => ChatMessage(
        id: id,
        senderId: m['senderId'] as String? ?? '',
        text: m['text'] as String? ?? '',
        sentAt: DateTime.fromMillisecondsSinceEpoch(
          (m['sentAt'] as num? ?? 0).toInt(),
        ),
        offerAmount: (m['offerAmount'] as num?)?.toInt(),
        offerNote: m['offerNote'] as String? ?? '',
      );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.unread,
  });

  final String id;
  final NotifKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool unread;

  bool get isNew => DateTime.now().difference(createdAt).inHours < 24;

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) =>
      AppNotification(
        id: id,
        kind: _enumByName(NotifKind.values, m['kind'], NotifKind.approved),
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (m['createdAt'] as num? ?? 0).toInt(),
        ),
        unread: m['unread'] as bool? ?? false,
      );
}

/// One listing with all of its open (or resolved) reports grouped together.
class AdminReport {
  const AdminReport({
    required this.listingId,
    required this.listingTitle,
    required this.listingImage,
    required this.reason,
    required this.reporterName,
    required this.count,
    required this.latest,
    required this.resolved,
  });

  final String listingId;
  final String listingTitle;
  final String listingImage;
  final String reason;
  final String reporterName;
  final int count;
  final DateTime latest;
  final bool resolved;
}

class AdminStats {
  const AdminStats({
    required this.activeListings,
    required this.newToday,
    required this.registeredUsers,
    required this.openReports,
    required this.weekly,
  });

  final int activeListings;
  final int newToday;
  final int registeredUsers;
  final int openReports;
  final List<int> weekly; // Mon..Sun, listings created per day
}
