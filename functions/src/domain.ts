export type ListingReview = {
  flags: string[];
  status: 'pending' | 'approved';
};

export function reviewListing(data: Record<string, unknown>): ListingReview {
  const flags: string[] = [];
  const price = data.price;
  const description = data.description;
  const images = data.images;

  if (typeof price === 'number' && price < 500) {
    flags.push('Price looks too low');
  }
  if (typeof description === 'string' && description.trim().length < 15) {
    flags.push('Missing condition details');
  }
  if (Array.isArray(images) && images.length < 2) {
    flags.push('Only one photo');
  }

  return { flags, status: flags.length === 0 ? 'approved' : 'pending' };
}

export type OrderRequestItem = { listingId: string; price: number };

export function parseOrderItems(value: unknown): OrderRequestItem[] {
  if (!Array.isArray(value) || value.length === 0 || value.length > 20) {
    throw new TypeError('An order must contain between 1 and 20 items.');
  }

  const ids = new Set<string>();
  return value.map((entry) => {
    if (typeof entry !== 'object' || entry === null || Array.isArray(entry)) {
      throw new TypeError('Each order item must be an object.');
    }
    const item = entry as Record<string, unknown>;
    if (
      typeof item.listingId !== 'string' ||
      item.listingId.length === 0 ||
      item.listingId.length > 128 ||
      !Number.isSafeInteger(item.price) ||
      (item.price as number) <= 0 ||
      (item.price as number) >= 100_000_000
    ) {
      throw new TypeError('Order item data is invalid.');
    }
    if (ids.has(item.listingId)) {
      throw new TypeError('An order cannot contain the same listing twice.');
    }
    ids.add(item.listingId);
    return { listingId: item.listingId, price: item.price as number };
  });
}

export const reportReasons = [
  'Suspected scam',
  'Prohibited item',
  'Misleading photos',
  'Other',
] as const;
