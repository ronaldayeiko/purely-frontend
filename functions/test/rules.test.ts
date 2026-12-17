import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { after, afterEach, before, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  updateDoc,
} from 'firebase/firestore';
import { ref, uploadBytes } from 'firebase/storage';

const root = path.resolve(__dirname, '../../../');
let env: RulesTestEnvironment | undefined;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-marketplace',
    firestore: { rules: readFileSync(path.join(root, 'firestore.rules'), 'utf8') },
    storage: { rules: readFileSync(path.join(root, 'storage.rules'), 'utf8') },
  });
});

afterEach(async () => {
  if (!env) return;
  await env.clearFirestore();
  await env.clearStorage();
});

after(async () => {
  await env?.cleanup();
});

const publicUser = {
  name: 'Amina Mwangi',
  nameLower: 'amina mwangi',
  location: 'Nairobi',
  memberSince: 2024,
  rating: 0,
  status: 'verified',
  joinedAt: 1_700_000_000_000,
};

const listing = (sellerId: string, status = 'pending') => ({
  title: 'Used bicycle',
  price: 20_000,
  location: 'Nairobi',
  category: 'Vehicles',
  description: 'A bicycle in excellent condition',
  condition: 'Used, good',
  images: ['https://example.test/one.jpg', 'https://example.test/two.jpg'],
  sellerId,
  sellerName: 'Amina Mwangi',
  sellerRating: 0,
  sellerSince: 2024,
  createdAt: 1_700_000_000_000,
  details: {},
  status,
  flags: [],
});

async function seed(pathname: string, data: Record<string, unknown>): Promise<void> {
  await env!.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), pathname), data);
  });
}

function userDb(uid: string, admin = false) {
  return env!.authenticatedContext(uid, {
    email_verified: true,
    ...(admin ? { admin: true } : {}),
  }).firestore();
}

test('private user profile is owner/admin-only; profile controls are protected', async () => {
  await seed('users/alice', publicUser);
  await seed('users/alice/private/profile', {
    email: 'alice@example.test',
    phone: '+254700000000',
  });

  test('push tokens are owner-scoped and have a strict shape', async () => {
    await seed('users/alice', publicUser);
    const token = doc(userDb('alice'), 'users/alice/pushTokens/fcm-token');
    await assertSucceeds(setDoc(token, {
      createdAt: serverTimestamp(),
      platform: 'android',
    }));
    await assertSucceeds(getDoc(token));
    await assertFails(setDoc(
      doc(userDb('bob'), 'users/alice/pushTokens/other-token'),
      { createdAt: serverTimestamp(), platform: 'android' },
    ));
    await assertFails(setDoc(
      doc(userDb('alice'), 'users/alice/pushTokens/bad-token'),
      { createdAt: serverTimestamp(), platform: 'android', extra: true },
    ));
    await assertSucceeds(deleteDoc(token));
  });
  await assertSucceeds(getDoc(doc(userDb('alice'), 'users/alice/private/profile')));
  await assertFails(getDoc(doc(userDb('bob'), 'users/alice/private/profile')));
  await assertSucceeds(getDoc(doc(userDb('admin', true), 'users/alice/private/profile')));
  await assertFails(updateDoc(doc(userDb('alice'), 'users/alice'), { rating: 5 }));
  await assertFails(updateDoc(doc(userDb('alice'), 'users/alice'), { status: 'suspended' }));
  await assertFails(updateDoc(doc(userDb('alice'), 'users/alice'), { isAdmin: true }));
});

test('public listing reads are status-gated; owners can only create pending valid listings', async () => {
  await seed('listings/live', listing('alice', 'approved'));
  await seed('listings/pending', listing('alice'));
  await assertSucceeds(getDoc(doc(env!.unauthenticatedContext().firestore(), 'listings/live')));
  await assertFails(getDoc(doc(env!.unauthenticatedContext().firestore(), 'listings/pending')));
  await assertSucceeds(getDoc(doc(userDb('alice'), 'listings/pending')));
  await assertFails(getDoc(doc(userDb('bob'), 'listings/pending')));

  await assertSucceeds(setDoc(doc(userDb('alice'), 'listings/new'), listing('alice')));
  await assertFails(setDoc(doc(userDb('alice'), 'listings/client-approved'), listing('alice', 'approved')));
  await assertFails(setDoc(
    doc(userDb('alice'), 'listings/short-title'),
    { ...listing('alice'), title: 'No' },
  ));
  await assertFails(setDoc(doc(env!.authenticatedContext('unverified').firestore(), 'listings/unverified'), listing('unverified')));
  await assertFails(updateDoc(doc(userDb('alice'), 'listings/pending'), { status: 'approved' }));
  await assertFails(updateDoc(doc(userDb('alice'), 'listings/pending'), { sellerId: 'bob' }));
  await assertFails(updateDoc(doc(userDb('alice'), 'listings/pending'), { createdAt: 1 }));
});

test('only buyers, sellers and admins can read orders; clients cannot write orders', async () => {
  await seed('orders/order-1', {
    buyerId: 'buyer',
    sellerIds: ['seller'],
    items: [],
    total: 1000,
    status: 'Awaiting seller',
    createdAt: 1,
  });
  await assertSucceeds(getDoc(doc(userDb('buyer'), 'orders/order-1')));
  await assertSucceeds(getDoc(doc(userDb('seller'), 'orders/order-1')));
  await assertSucceeds(getDoc(doc(userDb('admin', true), 'orders/order-1')));
  await assertFails(getDoc(doc(userDb('stranger'), 'orders/order-1')));
  await assertFails(setDoc(doc(userDb('buyer'), 'orders/fake'), { buyerId: 'buyer' }));
});

test('conversation participants can read; clients cannot forge messages', async () => {
  await seed('conversations/convo', {
    listingId: 'listing',
    buyerId: 'buyer',
    sellerId: 'seller',
    participants: ['buyer', 'seller'],
    lastMessage: '',
    lastAt: 1,
  });
  await seed('conversations/convo/messages/hello', {
    senderId: 'buyer',
    text: 'Hello',
    sentAt: 1,
  });
  await assertSucceeds(getDoc(doc(userDb('buyer'), 'conversations/convo/messages/hello')));
  await assertFails(getDoc(doc(userDb('stranger'), 'conversations/convo/messages/hello')));
  await assertFails(setDoc(
    doc(userDb('buyer'), 'conversations/convo/messages/forged'),
    { senderId: 'buyer', text: 'Forged', sentAt: 2 },
  ));
  await assertFails(updateDoc(doc(userDb('buyer'), 'conversations/convo'), { lastMessage: 'Forged' }));
});

test('reports are admin-only and notifications are owner-markable but server-created', async () => {
  await seed('reports/report-1', {
    reporterId: 'alice',
    listingId: 'listing',
    reason: 'Other',
    resolved: false,
  });
  await seed('notifications/note-1', {
    userId: 'alice',
    title: 'Listing approved',
    unread: true,
  });
  await assertFails(getDoc(doc(userDb('alice'), 'reports/report-1')));
  await assertSucceeds(getDoc(doc(userDb('admin', true), 'reports/report-1')));
  await assertFails(setDoc(doc(userDb('alice'), 'reports/forged'), {
    reporterId: 'alice',
    listingId: 'listing',
    reason: 'Other',
    resolved: false,
  }));
  await assertSucceeds(getDoc(doc(userDb('alice'), 'notifications/note-1')));
  await assertFails(getDoc(doc(userDb('bob'), 'notifications/note-1')));
  await assertFails(setDoc(doc(userDb('alice'), 'notifications/forged'), { userId: 'alice' }));
  await assertSucceeds(updateDoc(doc(userDb('alice'), 'notifications/note-1'), { unread: false }));
  await assertFails(updateDoc(doc(userDb('alice'), 'notifications/note-1'), { title: 'Forged' }));
});

test('saved items are scoped to their owner', async () => {
  await assertSucceeds(setDoc(doc(userDb('alice'), 'users/alice/saved/listing-1'), { savedAt: 1 }));
  await assertFails(getDoc(doc(userDb('bob'), 'users/alice/saved/listing-1')));
  await assertFails(deleteDoc(doc(userDb('bob'), 'users/alice/saved/listing-1')));
});

test('listing storage enforces owner, size, and image content type', async () => {
  await seed('listings/photo-owner', listing('alice', 'pending'));
  const alice = env!.authenticatedContext('alice').storage();
  const bob = env!.authenticatedContext('bob').storage();
  await assertSucceeds(uploadBytes(
    ref(alice, 'listings/photo-owner/photo.jpg'),
    new Uint8Array([1, 2, 3]),
    { contentType: 'image/jpeg' },
  ));
  await assertFails(uploadBytes(
    ref(bob, 'listings/photo-owner/not-owner.jpg'),
    new Uint8Array([1]),
    { contentType: 'image/jpeg' },
  ));
  await assertFails(uploadBytes(
    ref(alice, 'listings/photo-owner/not-an-image.txt'),
    new Uint8Array([1]),
    { contentType: 'text/plain' },
  ));
  await assertFails(uploadBytes(
    ref(alice, 'listings/photo-owner/too-large.jpg'),
    new Uint8Array(5 * 1024 * 1024 + 1),
    { contentType: 'image/jpeg' },
  ));
});
