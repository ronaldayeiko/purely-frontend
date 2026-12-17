import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { getStorage } from 'firebase-admin/storage';
import { onDocumentCreated, onDocumentDeleted, onDocumentWritten } from 'firebase-functions/v2/firestore';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { defineInt } from 'firebase-functions/params';
import { parseOrderItems, reportReasons, reviewListing } from './domain';

if (getApps().length === 0) initializeApp();

const db = getFirestore();
const autoHideThreshold = defineInt('REPORT_AUTO_HIDE_THRESHOLD', { default: 5 });
const region = 'us-central1';

function requireUser(request: { auth?: { uid: string; token: Record<string, unknown> } | null }): string {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in is required.');
  return uid;
}

function requireAdmin(request: { auth?: { uid: string; token: Record<string, unknown> } | null }): string {
  const uid = requireUser(request);
  if (request.auth?.token.admin !== true) {
    throw new HttpsError('permission-denied', 'Administrator access is required.');
  }
  return uid;
}

async function requireActiveUser(uid: string): Promise<void> {
  const user = await db.collection('users').doc(uid).get();
  if (!user.exists || user.get('status') === 'suspended') {
    throw new HttpsError('permission-denied', 'This account is unavailable.');
  }
}

function consumeRateLimit(
  transaction: FirebaseFirestore.Transaction,
  uid: string,
  now: number,
  maxPerMinute: number,
  snapshot: FirebaseFirestore.DocumentSnapshot,
): void {
  const minute = Math.floor(now / 60_000);
  const currentMinute = snapshot.get('minute');
  const currentCount = currentMinute === minute ? Number(snapshot.get('count') ?? 0) : 0;
  if (currentCount >= maxPerMinute) {
    throw new HttpsError('resource-exhausted', 'Please wait before trying again.');
  }
  transaction.set(snapshot.ref, {
    minute,
    count: currentCount + 1,
    updatedAt: now,
  });
}

function contentChanged(
  before: FirebaseFirestore.DocumentData | undefined,
  after: FirebaseFirestore.DocumentData,
): boolean {
  if (!before) return true;
  const managed = new Set(['status', 'flags']);
  const keys = new Set([...Object.keys(before), ...Object.keys(after)]);
  for (const key of keys) {
    if (!managed.has(key) && JSON.stringify(before[key]) !== JSON.stringify(after[key])) {
      return true;
    }
  }
  return false;
}

export const onListingWrite = onDocumentWritten(
  { document: 'listings/{listingId}', region },
  async (event) => {
    const after = event.data?.after;
    if (!after?.exists) return;
    const listing = after.data();
    if (!listing) return;
    if (!contentChanged(event.data?.before.exists ? event.data.before.data() : undefined, listing)) {
      return;
    }

    const [seller, reportStats] = await Promise.all([
      db.collection('users').doc(String(listing.sellerId ?? '')).get(),
      db.collection('listingStats').doc(after.id).get(),
    ]);
    const suspended = seller.get('status') === 'suspended';
    const reported = Number(reportStats.get('count') ?? 0) >= autoHideThreshold.value();
    const review = reviewListing(listing);
    const status = suspended || reported ? 'rejected' : review.status;
    if (listing.status !== status || JSON.stringify(listing.flags ?? []) !== JSON.stringify(review.flags)) {
      if (status === 'approved' && listing.status !== 'approved') {
        await db.collection('notifications').doc(`listing-approved-${after.id}`).set({
          userId: String(listing.sellerId ?? ''),
          kind: 'approved',
          title: 'Listing approved',
          body: `${String(listing.title ?? 'Your listing')} is now live.`,
          createdAt: Date.now(),
          unread: true,
        });
      }
      await after.ref.update({ status, flags: review.flags });
    }
  },
);

export const onReportCreate = onDocumentCreated(
  { document: 'reports/{reportId}', region },
  async (event) => {
    const report = event.data?.data();
    if (!report) return;
    const listingId = report.listingId;
    if (typeof listingId !== 'string' || listingId.length === 0) return;

    const statRef = db.collection('listingStats').doc(listingId);
    const listingRef = db.collection('listings').doc(listingId);
    await db.runTransaction(async (transaction) => {
      const [stats, listing] = await Promise.all([
        transaction.get(statRef),
        transaction.get(listingRef),
      ]);
      const count = Number(stats.get('count') ?? 0) + 1;
      transaction.set(statRef, { count, updatedAt: Date.now() }, { merge: true });
      if (listing.exists && count >= autoHideThreshold.value()) {
        transaction.update(listingRef, { status: 'rejected' });
      }
    });
  },
);

export const sendPushNotification = onDocumentCreated(
  { document: 'notifications/{notificationId}', region },
  async (event) => {
    const data = event.data?.data();
    const userId = String(data?.userId ?? '');
    if (!data || userId.length === 0) return;

    const tokenSnapshot = await db.collection('users').doc(userId)
      .collection('pushTokens').get();
    const tokens = tokenSnapshot.docs.map((doc) => doc.id);
    if (tokens.length === 0) return;

    const response = await getMessaging().sendEachForMulticast({
      tokens,
      notification: {
        title: String(data.title ?? 'Marketplace'),
        body: String(data.body ?? ''),
      },
      data: {
        route: 'notifications',
        notificationId: event.params.notificationId,
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'marketplace_notifications',
          sound: 'default',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
          },
        },
      },
    });

    const invalidCodes = new Set([
      'messaging/invalid-registration-token',
      'messaging/registration-token-not-registered',
    ]);
    await Promise.all(response.responses.map(async (result, index) => {
      if (!result.success && invalidCodes.has(result.error?.code ?? '')) {
        await tokenSnapshot.docs[index]?.ref.delete();
      }
    }));
  },
);

export const onUserStatusChange = onDocumentWritten(
  { document: 'users/{uid}', region },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!after || after.status !== 'suspended' || before?.status === 'suspended') return;

    const uid = event.params.uid;
    const listings = await db.collection('listings')
      .where('sellerId', '==', uid)
      .where('status', '==', 'approved')
      .get();
    for (let offset = 0; offset < listings.docs.length; offset += 400) {
      const batch = db.batch();
      for (const doc of listings.docs.slice(offset, offset + 400)) {
        batch.update(doc.ref, { status: 'rejected' });
      }
      await batch.commit();
    }
    await getAuth().revokeRefreshTokens(uid);
  },
);

export const createOrder = onCall({ region, enforceAppCheck: true }, async (request) => {
  const buyerId = requireUser(request);
  await requireActiveUser(buyerId);
  let items;
  try {
    items = parseOrderItems(request.data?.items);
  } catch (error) {
    throw new HttpsError('invalid-argument', error instanceof Error ? error.message : 'Invalid order.');
  }

  const orderRef = db.collection('orders').doc();
  const listingRefs = items.map((item) => db.collection('listings').doc(item.listingId));
  const order = await db.runTransaction(async (transaction) => {
    const snapshots = await Promise.all(listingRefs.map((ref) => transaction.get(ref)));
    let total = 0;
    const sellers = new Set<string>();
    const orderItems = snapshots.map((snapshot, index) => {
      const requested = items[index];
      if (!snapshot.exists || snapshot.get('status') !== 'approved') {
        throw new HttpsError('failed-precondition', 'A cart item is no longer available.');
      }
      const listing = snapshot.data()!;
      if (listing.price !== requested.price) {
        throw new HttpsError('failed-precondition', 'A cart price has changed. Refresh your cart.');
      }
      if (listing.sellerId === buyerId) {
        throw new HttpsError('failed-precondition', 'You cannot order your own listing.');
      }
      if (!Number.isSafeInteger(listing.price) || listing.price <= 0) {
        throw new HttpsError('failed-precondition', 'A listing has an invalid price.');
      }
      total += listing.price;
      sellers.add(String(listing.sellerId));
      return {
        listingId: snapshot.id,
        title: String(listing.title),
        price: listing.price as number,
        image: Array.isArray(listing.images) ? String(listing.images[0] ?? '') : '',
      };
    });
    if (total >= 100_000_000) {
      throw new HttpsError('failed-precondition', 'The order total is too high.');
    }
    const data = {
      buyerId,
      sellerIds: [...sellers],
      items: orderItems,
      total,
      status: 'Awaiting seller',
      paymentMethod: 'cash_on_meetup',
      createdAt: Date.now(),
    };
    transaction.create(orderRef, data);
    for (const sellerId of sellers) {
      transaction.create(db.collection('notifications').doc(), {
        userId: sellerId,
        kind: 'offer',
        title: 'New order',
        body: `A buyer placed an order for ${orderItems.length} item${orderItems.length === 1 ? '' : 's'}.`,
        createdAt: Date.now(),
        unread: true,
      });
    }
    return { id: orderRef.id, ...data };
  });
  return order;
});

export const createReport = onCall({ region, enforceAppCheck: true }, async (request) => {
  const reporterId = requireUser(request);
  await requireActiveUser(reporterId);
  const listingId = request.data?.listingId;
  const reason = request.data?.reason;
  if (typeof listingId !== 'string' || listingId.length === 0 || listingId.length > 128) {
    throw new HttpsError('invalid-argument', 'A valid listing is required.');
  }
  if (typeof reason !== 'string' || !reportReasons.includes(reason as (typeof reportReasons)[number])) {
    throw new HttpsError('invalid-argument', 'Choose a valid report reason.');
  }
  const now = Date.now();
  const listingRef = db.collection('listings').doc(listingId);
  const limitRef = db.collection('rateLimits').doc(`${reporterId}_reports`);
  const reportRef = db.collection('reports').doc();

  await db.runTransaction(async (transaction) => {
    const [listing, limit] = await Promise.all([
      transaction.get(listingRef),
      transaction.get(limitRef),
    ]);
    if (!listing.exists || listing.get('status') !== 'approved') {
      throw new HttpsError('not-found', 'This listing is not available.');
    }
    consumeRateLimit(transaction, reporterId, now, 5, limit);
    transaction.create(reportRef, {
      listingId,
      listingTitle: String(listing.get('title') ?? ''),
      listingImage: String((listing.get('images') as string[] | undefined)?.[0] ?? ''),
      reason,
      reporterId,
      createdAt: now,
      resolved: false,
    });
  });
  return { reportId: reportRef.id };
});

export const sendMessage = onCall({ region, enforceAppCheck: true }, async (request) => {
  const senderId = requireUser(request);
  await requireActiveUser(senderId);
  const conversationId = request.data?.conversationId;
  const text = request.data?.text;
  const offerAmount = request.data?.offerAmount;
  const offerNote = request.data?.offerNote ?? '';
  if (typeof conversationId !== 'string' || conversationId.length === 0 || conversationId.length > 128) {
    throw new HttpsError('invalid-argument', 'A valid conversation is required.');
  }
  if (typeof text !== 'string' || text.trim().length === 0 || text.length > 2_000) {
    throw new HttpsError('invalid-argument', 'Messages must contain 1 to 2,000 characters.');
  }
  if (
    offerAmount !== undefined &&
    (!Number.isSafeInteger(offerAmount) || offerAmount <= 0 || offerAmount >= 100_000_000)
  ) {
    throw new HttpsError('invalid-argument', 'Offers must be positive whole-number amounts.');
  }
  if (typeof offerNote !== 'string' || offerNote.length > 500) {
    throw new HttpsError('invalid-argument', 'Offer notes cannot exceed 500 characters.');
  }

  const now = Date.now();
  const conversationRef = db.collection('conversations').doc(conversationId);
  const limitRef = db.collection('rateLimits').doc(`${senderId}_messages`);
  const messageRef = conversationRef.collection('messages').doc();
  const notificationRef = db.collection('notifications').doc();
  await db.runTransaction(async (transaction) => {
    const [conversation, limit] = await Promise.all([
      transaction.get(conversationRef),
      transaction.get(limitRef),
    ]);
    const participants = conversation.get('participants') as string[] | undefined;
    if (!conversation.exists || !participants?.includes(senderId)) {
      throw new HttpsError('permission-denied', 'You are not a participant in this conversation.');
    }
    consumeRateLimit(transaction, senderId, now, 30, limit);
    transaction.create(messageRef, {
      senderId,
      text: text.trim(),
      sentAt: now,
      ...(offerAmount === undefined ? {} : { offerAmount, offerNote: offerNote.trim() }),
    });
    transaction.update(conversationRef, { lastMessage: text.trim(), lastAt: now });
    const recipientId = participants.find((uid) => uid !== senderId);
    if (recipientId) {
      transaction.create(notificationRef, {
        userId: recipientId,
        kind: offerAmount === undefined ? 'message' : 'offer',
        title: offerAmount === undefined ? 'New message' : 'New offer',
        body: text.trim(),
        createdAt: now,
        unread: true,
      });
    }
  });
  return { messageId: messageRef.id };
});

export const respondToOrder = onCall({ region, enforceAppCheck: true }, async (request) => {
  const sellerId = requireUser(request);
  await requireActiveUser(sellerId);
  const orderId = request.data?.orderId;
  const decision = request.data?.decision;
  if (typeof orderId !== 'string' || !['confirmed', 'declined'].includes(decision)) {
    throw new HttpsError('invalid-argument', 'Invalid order response.');
  }
  const ref = db.collection('orders').doc(orderId);
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const sellerIds = snapshot.get('sellerIds') as string[] | undefined;
    if (!snapshot.exists || !sellerIds?.includes(sellerId)) {
      throw new HttpsError('permission-denied', 'You cannot respond to this order.');
    }
    if (snapshot.get('status') !== 'Awaiting seller') {
      throw new HttpsError('failed-precondition', 'This order has already been handled.');
    }
    transaction.update(ref, {
      status: decision === 'confirmed' ? 'Confirmed by seller' : 'Declined by seller',
      sellerResponseAt: Date.now(),
    });
  });
  return { success: true };
});

export const adminStats = onCall({ region, enforceAppCheck: true }, async (request) => {
  const uid = requireAdmin(request);
  await requireActiveUser(uid);
  const snapshot = await db.collection('stats').doc('daily').get();
  return snapshot.data() ?? {
    activeListings: 0,
    newToday: 0,
    registeredUsers: 0,
    openReports: 0,
    weekly: Array(7).fill(0),
  };
});

export const writeDailyStats = onSchedule(
  { schedule: 'every day 00:05', timeZone: 'UTC', region },
  async () => {
    const today = new Date();
    today.setUTCHours(0, 0, 0, 0);
    const start = today.getTime();
    const active = await db.collection('listings')
      .where('status', '==', 'approved')
      .count()
      .get();
    const users = await db.collection('users').count().get();
    const reports = await db.collection('reports')
      .where('resolved', '==', false)
      .count()
      .get();
    const weekly: number[] = [];
    for (let daysAgo = 6; daysAgo >= 0; daysAgo--) {
      const dayStart = start - daysAgo * 86_400_000;
      const dayEnd = dayStart + 86_400_000;
      const count = await db.collection('listings')
        .where('createdAt', '>=', dayStart)
        .where('createdAt', '<', dayEnd)
        .count()
        .get();
      weekly.push(count.data().count);
    }
    const todayCount = weekly[6] ?? 0;
    await db.collection('stats').doc('daily').set({
      activeListings: active.data().count,
      newToday: todayCount,
      registeredUsers: users.data().count,
      openReports: reports.data().count,
      weekly,
      updatedAt: FieldValue.serverTimestamp(),
    });
  },
);

export const deleteListingPhotos = onDocumentDeleted(
  { document: 'listings/{listingId}', region },
  async (event) => {
    await getStorage().bucket().deleteFiles({
      prefix: `listings/${event.params.listingId}/`,
      force: true,
    });
  },
);

export { requireAdmin };
