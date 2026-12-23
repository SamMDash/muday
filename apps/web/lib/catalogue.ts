export const CATEGORIES = [
  { label: 'Habesha Dress', slug: 'habesha-dress', code: 'HABESHA DRESS' },
  { label: 'Chiffon', slug: 'chiffon', code: 'CHIFFON' },
  { label: 'Leather', slug: 'leather', code: 'LEATHER' },
  { label: 'Jewellery', slug: 'jewelries', code: 'JEWELRIES' },
  { label: 'Arts & Home', slug: 'others', code: 'OTHERS' },
] as const;

export const PRODUCT_SUBCATEGORIES = {
  'HABESHA DRESS': [
    "MEN'S HABESHA WEAR",
    'CASUAL HABESHA DRESS',
    'WEDDING HABESHA DRESS',
    'MODERN HABESHA DRESS',
  ],
  CHIFFON: ['DRESSES', 'SCARVES', 'EVENING WEAR', 'CASUAL WEAR'],
  LEATHER: ['JACKET', 'BAGS', 'SHOES', 'LEATHER ACCESSORIES'],
  JEWELRIES: ['NECKLACE', 'BRACELET', 'RINGS', 'EARRING'],
  OTHERS: ['ARTS', 'BOOKS', 'HOME DECOR', 'MISCELLANEOUS'],
} as const;

export function money(amount: number | string | null, currency = 'ETB') {
  const value = typeof amount === 'string' ? Number(amount) : (amount ?? 0);
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: currency || 'ETB',
    maximumFractionDigits: 0,
  }).format(value);
}

export function categoryCodeFromSlug(slug: string) {
  return CATEGORIES.find((c) => c.slug === slug)?.code ?? null;
}

/** "MEN'S HABESHA WEAR" → "Men's Habesha Wear" */
export function prettify(value: string | null | undefined) {
  if (!value) return '';
  return value
    .toLowerCase()
    .replace(/(^|[\s\-/])[a-z]/g, (match) => match.toUpperCase());
}

/** Parse an optional price query without allowing NaN or Infinity into PostgREST filters. */
export function parsePriceFilter(value: string | undefined): number | null {
  if (value == null || value.trim() === '') return null;
  const parsed = Number(value);
  return Number.isFinite(parsed) && parsed >= 0 ? parsed : null;
}
