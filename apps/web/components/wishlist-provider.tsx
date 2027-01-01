'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';

export type WishLine = {
  id: string;
  name: string;
  href: string;
  price: number;
  currency: string;
  image: string | null;
  addedAt: number;
  availability?: 'unknown' | 'active' | 'out_of_stock' | 'unavailable';
};

type WishlistContextValue = {
  items: WishLine[];
  count: number;
  has: (id: string) => boolean;
  toggle: (line: Omit<WishLine, 'addedAt'>) => void;
  remove: (id: string) => void;
  clear: () => void;
  ready: boolean;
};

const STORAGE_KEY = 'muday.wishlist.v1';
const WishlistContext = createContext<WishlistContextValue | null>(null);

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function isSafeWishlistHref(value: unknown): value is string {
  return typeof value === 'string' &&
    value.startsWith('/product/') &&
    !value.startsWith('//') &&
    !value.includes('\\');
}

function isSafeWishlistImage(value: unknown): value is string | null {
  if (value === null || value === undefined || value === '') return true;
  if (typeof value !== 'string') return false;
  try {
    const url = new URL(value);
    return url.protocol === 'https:' && (
      url.hostname === 'res.cloudinary.com' ||
      url.hostname === 'images.unsplash.com' ||
      url.hostname.endsWith('.supabase.co')
    );
  } catch {
    return false;
  }
}

function isValidWishLine(value: unknown): value is WishLine {
  if (!value || typeof value !== 'object') return false;
  const line = value as Partial<WishLine>;
  return typeof line.id === 'string' && UUID_PATTERN.test(line.id) &&
    typeof line.name === 'string' && line.name.trim().length > 0 && line.name.length <= 200 &&
    isSafeWishlistHref(line.href) &&
    typeof line.price === 'number' && Number.isFinite(line.price) && line.price >= 0 &&
    typeof line.currency === 'string' && /^[A-Z]{3}$/.test(line.currency) &&
    isSafeWishlistImage(line.image) &&
    typeof line.addedAt === 'number' && Number.isFinite(line.addedAt) && line.addedAt >= 0 &&
    (line.availability === undefined || ['unknown', 'active', 'out_of_stock', 'unavailable'].includes(line.availability));
}

function readStored(): WishLine[] {
  if (typeof window === 'undefined') return [];
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return [];
    const parsed: unknown = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.filter(isValidWishLine) : [];
  } catch {
    return [];
  }
}

export function WishlistProvider({ children }: { children: React.ReactNode }) {
  const [items, setItems] = useState<WishLine[]>([]);
  const [ready, setReady] = useState(false);

  const refreshAvailability = useCallback(async (saved: WishLine[]) => {
    if (saved.length === 0) return;
    const ids = [...new Set(saved.map((line) => line.id))];
    try {
      const response = await fetch(`/api/products/availability?ids=${encodeURIComponent(ids.join(','))}`, { cache: 'no-store' });
      if (!response.ok) return;
      const payload = await response.json() as { listings?: Array<{ id: string; status: string; listingState: string; availabilityStatus: string | null; countInStock: number | null }> };
      const byId = new Map((payload.listings ?? []).map((listing) => [listing.id, listing]));
      setItems((current) => current.map((line) => {
        const listing = byId.get(line.id);
        const availability = !listing || listing.status !== 'approved' || listing.listingState !== 'active'
          ? 'unavailable'
          : listing.availabilityStatus === 'sold' || listing.availabilityStatus === 'out_of_stock' || listing.countInStock === 0
            ? 'out_of_stock'
            : 'active';
        return line.availability === availability ? line : { ...line, availability };
      }));
    } catch {
      // Keep saved items intact when the availability service is unreachable.
    }
  }, []);

  useEffect(() => {
    const saved = readStored();
    setItems(saved);
    setReady(true);
    void refreshAvailability(saved);
    const onFocus = () => void refreshAvailability(readStored());
    window.addEventListener('focus', onFocus);
    return () => window.removeEventListener('focus', onFocus);
  }, [refreshAvailability]);

  useEffect(() => {
    if (!ready) return;
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(items));
    } catch {
      /* storage full or blocked: the wishlist simply stays in memory */
    }
  }, [items, ready]);

  useEffect(() => {
    const onStorage = (event: StorageEvent) => {
      if (event.key === STORAGE_KEY) setItems(readStored());
    };
    window.addEventListener('storage', onStorage);
    return () => window.removeEventListener('storage', onStorage);
  }, []);

  const has = useCallback((id: string) => items.some((line) => line.id === id), [items]);

  const toggle = useCallback((line: Omit<WishLine, 'addedAt'>) => {
    if (!isValidWishLine({ ...line, addedAt: Date.now() })) return;
    setItems((current) =>
      current.some((item) => item.id === line.id)
        ? current.filter((item) => item.id !== line.id)
        : [{ ...line, addedAt: Date.now(), availability: 'active' }, ...current],
    );
  }, []);

  const remove = useCallback((id: string) => {
    setItems((current) => current.filter((item) => item.id !== id));
  }, []);

  const clear = useCallback(() => setItems([]), []);

  const value = useMemo(
    () => ({ items, count: items.length, has, toggle, remove, clear, ready }),
    [items, has, toggle, remove, clear, ready],
  );

  return <WishlistContext.Provider value={value}>{children}</WishlistContext.Provider>;
}

export function useWishlist() {
  const context = useContext(WishlistContext);
  if (!context) throw new Error('useWishlist must be used inside WishlistProvider');
  return context;
}
