# Marketplace (Flutter)

A second-hand marketplace with a shopper app and an admin console, built from the
design screens.

## Shopper app
- Welcome, sign in, sign up.
- Home: search bar, filter button, category chips, product grid, notifications
  and cart with badges.
- Search: recent searches, popular categories, results.
- Filters: category, price range, condition, location, sort, live result count.
- Product detail: photo gallery, price, Make an offer, seller card with Call,
  Share, Report listing, save (heart), Add to Cart, Message Seller.
- Make an offer: three suggested offers around 90% of the asking price, optional
  note, sent through chat as an offer bubble.
- Sell: up to 10 photos, title, price, category, condition, location,
  description. Weak listings go to review (see "Listing review" below).
- Listing live screen after posting.
- My listings: status (Live / In review / Rejected), edit, delete.
- Saved items, Orders, Cart and checkout, Chats and message threads.
- Notifications: All / Offers / Messages, mark all read.
- Profile: stats, edit profile (name, location, phone), Payments, Appearance
  (Light / Dark / Automatic), Help & support, sign out.

## Admin console
Admins sign in and land in the console instead of the shop.
- Overview: active listings, new today, registered users, open reports, weekly
  listings chart, and a "Needs review" list.
- Listings: Pending / Approved / Rejected with approve, reject, remove and restore.
- Users: search by name or phone, filter Verified / Flagged / Suspended, tap a
  user to verify, flag or suspend them. Suspended users cannot sign in and their
  listings are hidden from shoppers.
- Reports: Open / Listings / Users / Resolved. Reports are grouped per listing.
  Dismiss keeps the listing; Remove listing takes it down.
- Settings: appearance, admin account, sign out.

### Listing review
A listing goes live straight away unless it trips one of these checks, in which
case it goes to the admin queue with the reasons shown:
- Price under KSh 500 ("Price looks too low")
- Description under 15 characters ("Missing condition details")
- Fewer than two photos ("Only one photo")

These checks run in the app. For production, move them into a Cloud Function so
a modified client cannot skip them.

## Run it (no backend needed)
    flutter create . --platforms=android,ios    # only if android/ and ios/ are missing
    flutter pub get
    flutter run

`lib/main.dart` has `useFirebase = false`, so the app uses an in-memory backend
seeded with the design's listings, users, reports and notifications.

- Sign in with any email and a 6+ character password to use the shopper app.
- Sign in with an email that starts with `admin` (for example `admin@demo.com`)
  to open the admin console.
- Data resets on restart. The admin overview chart uses demo numbers in this
  mode; Firebase computes real counts.

## Switch to Firebase
1. Create a Firebase project, add Android and iOS apps, and run `flutterfire configure`.
2. In the console: enable Email/Password sign-in, create a Firestore database and a Storage bucket.
3. Set `useFirebase = true` in `lib/main.dart`.
4. Make yourself an admin: in Firestore open `users/{your uid}` and set `isAdmin` to `true`.
   (Sign up first in the app, then edit the document.)
5. Publish the rules below.
6. Deploy the Cloud Functions so notification documents send FCM pushes.

No composite indexes are needed. The app filters and sorts in code.

### Firestore rules (starting point)
    rules_version = '2';
    service cloud.firestore {
      match /databases/{db}/documents {
        function signedIn() { return request.auth != null; }
        function isAdmin() {
          return signedIn() &&
            get(/databases/$(db)/documents/users/$(request.auth.uid)).data.isAdmin == true;
        }

        match /users/{uid} {
          // Signed-in users can read profiles, because suspended sellers are hidden using
          // the users collection. Move email and phone to a private subcollection before release.
          allow read: if signedIn();
          allow create: if signedIn() && request.auth.uid == uid
                        && request.resource.data.isAdmin == false
                        && request.resource.data.status == 'verified';
          allow update: if isAdmin() || (signedIn() && request.auth.uid == uid
                        && request.resource.data.status == resource.data.status
                        && request.resource.data.isAdmin == resource.data.isAdmin);
          match /saved/{listingId} {
            allow read, write: if signedIn() && request.auth.uid == uid;
          }
          match /pushTokens/{token} {
            allow read, write: if signedIn() && request.auth.uid == uid;
          }
        }

        match /listings/{id} {
          allow read: if resource.data.status == 'approved'
                      || (signedIn() && resource.data.sellerId == request.auth.uid)
                      || isAdmin();
          allow create: if signedIn() && request.resource.data.sellerId == request.auth.uid;
          allow update: if isAdmin() || (signedIn() && resource.data.sellerId == request.auth.uid
                        && request.resource.data.status in ['pending', 'approved']);
          allow delete: if isAdmin() || (signedIn() && resource.data.sellerId == request.auth.uid);
        }

        match /orders/{id} {
          allow read: if signedIn() && (resource.data.buyerId == request.auth.uid || isAdmin());
          allow create: if signedIn() && request.resource.data.buyerId == request.auth.uid;
        }

        match /conversations/{id} {
          allow read, update: if signedIn() && request.auth.uid in resource.data.participants;
          allow create: if signedIn() && request.auth.uid in request.resource.data.participants;
          match /messages/{m} {
            allow read: if signedIn() && request.auth.uid in
              get(/databases/$(db)/documents/conversations/$(id)).data.participants;
            allow create: if signedIn() && request.resource.data.senderId == request.auth.uid
              && request.auth.uid in get(/databases/$(db)/documents/conversations/$(id)).data.participants;
          }
        }

        match /reports/{id} {
          allow create: if signedIn() && request.resource.data.reporterId == request.auth.uid;
          allow read, update: if isAdmin();
        }

        match /notifications/{id} {
          allow create: if signedIn();
          allow read, update: if signedIn() && resource.data.userId == request.auth.uid;
        }
      }
    }

### Storage rules (starting point)
    rules_version = '2';
    service firebase.storage {
      match /b/{bucket}/o {
        match /listings/{listingId}/{file} {
          allow read: if true;
          allow write: if request.auth != null && request.resource.size < 8 * 1024 * 1024
                       && request.resource.contentType.matches('image/.*');
        }
      }
    }

## iOS permissions
Add to `ios/Runner/Info.plist` so the photo picker and dialler work:

    <key>NSPhotoLibraryUsageDescription</key>
    <string>Choose photos for your listings.</string>
    <key>LSApplicationQueriesSchemes</key>
    <array><string>tel</string></array>

## Known gaps
- Listing review checks run in the app. Move them to a Cloud Function for production.
- Users can read each other's profile documents. Move contact details to a private subcollection.
- Push notifications require Firebase setup. The app saves FCM tokens, displays foreground
  notifications, opens the notifications screen on tap, and Cloud Functions send pushes
  for messages, offers, orders and listing approvals.
- Payments are arranged with the seller. There is no in-app payment.
- The project has not been compiled in this environment. Run `flutter analyze` and `flutter test` first.

## Tests
    flutter test
