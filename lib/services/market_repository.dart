import 'package:marketplace_app/models/models.dart';

/// Everything the app needs from a backend. Implemented by MockMarketRepository
/// (in-memory demo) and FirebaseMarketRepository.
abstract class MarketRepository {
  AppUser? get currentUser;
  Stream<AppUser?> authChanges();

  // Auth and profile
  Future<AppUser> signIn({required String email, required String password});
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> sendEmailVerification();
  Future<AppUser> refreshCurrentUser();
  Future<void> signOut();
  Future<AppUser> updateProfile({
    String? name,
    String? location,
    String? phone,
  });

  // Listings (customer)
  Future<List<Listing>> fetchListings(ListingFilter filter);
  Future<List<Listing>> myListings();
  Future<Listing> createListing(ListingDraft draft);
  Future<Listing> updateListing(Listing listing, ListingDraft draft);
  Future<void> deleteListing(String id);
  Future<void> reportListing(Listing listing, String reason);
  Future<List<Listing>> savedListings();
  Future<void> setSaved(String listingId, bool saved);

  // Orders
  Future<Order> placeOrder(List<Listing> items);
  Future<List<Order>> fetchOrders();

  // Chats and offers
  Future<String> openConversation(Listing listing);
  Future<List<ChatConversation>> conversations();
  Stream<List<ChatMessage>> messages(String conversationId);
  Future<void> sendMessage(String conversationId, String text);
  Future<void> sendOffer(String conversationId, int amount, String note);

  // Notifications
  Future<List<AppNotification>> notifications();
  Future<void> markAllNotificationsRead();
  Future<void> registerPushToken(String token);
  Future<void> unregisterPushToken(String token);

  // Admin
  Future<AdminStats> adminStats();
  Future<List<Listing>> moderationQueue(ListingStatus status);
  Future<void> setListingStatus(String id, ListingStatus status);
  Future<List<AppUser>> adminUsers({UserStatus? status, String query = ''});
  Future<int> listingCountFor(String userId);
  Future<void> setUserStatus(String uid, UserStatus status);
  Future<List<AdminReport>> adminReports({required bool resolved});
  Future<void> resolveReport(String listingId, {required bool removeListing});
}
