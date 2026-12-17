import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parseOrderItems, reportReasons, reviewListing } from '../src/domain';

test('listing review sends weak listings to pending with all reasons', () => {
  assert.deepEqual(
    reviewListing({ price: 499, description: 'Short', images: ['one.jpg'] }),
    {
      status: 'pending',
      flags: [
        'Price looks too low',
        'Missing condition details',
        'Only one photo',
      ],
    },
  );
});

test('listing review approves a complete listing', () => {
  assert.deepEqual(
    reviewListing({
      price: 500,
      description: 'Good condition with full details',
      images: ['one.jpg', 'two.jpg'],
    }),
    { status: 'approved', flags: [] },
  );
});

test('orders require unique, valid listing items', () => {
  assert.deepEqual(parseOrderItems([{ listingId: 'listing-1', price: 1200 }]), [
    { listingId: 'listing-1', price: 1200 },
  ]);
  assert.throws(() => parseOrderItems([]), TypeError);
  assert.throws(
    () =>
      parseOrderItems([
        { listingId: 'listing-1', price: 1200 },
        { listingId: 'listing-1', price: 1200 },
      ]),
    TypeError,
  );
  assert.throws(
    () => parseOrderItems([{ listingId: 'listing-1', price: 0 }]),
    TypeError,
  );
});

test('report reasons are a constrained set', () => {
  assert.ok(reportReasons.includes('Suspected scam'));
  assert.ok(!reportReasons.includes('Unlisted reason' as never));
});
