'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';

export type CartLine = {
  id: string;
  name: string;
  href: string;
  price: number;
  currency: string;
  image: string | null;
  quantity: number;
  availability?: 'unknown' | 'active' | 'out_of_stock' | 'unavailable';
};

type CartContextValue = {
  lines: CartLine[];
  count: number;
  subtotal: number;
  currency: string;
  ready: boolean;
  add: (line: Omit<CartLine, 'quantity'>, quantity?: number) => void;
  setQuantity: (id: string, quantity: number) => void;
  remove: (id: string) => void;
  clear: () => void;
};

const STORAGE_KEY = 'muday.cart.v1';
const CartContext = createContext<CartContextValue | null>(null);

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function isSafeProductHref(value: unknown): value is string {
  return typeof value === 'string' &&
    value.startsWith('/product/') &&
    !value.startsWith('//') &&
    !value.includes('\\');
}

function isSafeProductImage(value: unknown): value is string | null {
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

function isValidLine(value: unknown): value is CartLine {
  if (!value || typeof value !== 'object') return false;
  const line = value as Partial<CartLine>;
  return typeof line.id === 'string' && UUID_PATTERN.test(line.id) &&
    typeof line.name === 'string' && line.name.trim().length > 0 && line.name.length <= 200 &&
    isSafeProductHref(line.href) &&
    typeof line.price === 'number' && Number.isFinite(line.price) && line.price >= 0 &&
    typeof line.currency === 'string' && /^[A-Z]{3}$/.test(line.currency) &&
    isSafeProductImage(line.image) &&
    Number.isInteger(line.quantity) && (line.quantity as number) >= 1 && (line.quantity as number) <= 99 &&
    (line.availability === undefined || ['unknown', 'active', 'out_of_stock', 'unavailable'].includes(line.availability));
}

function read(): CartLine[] {
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return [];
    const parsed: unknown = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.filter(isValidLine) : [];
  } catch {
    return [];
  }
}

export function CartProvider({ children }: { children: React.ReactNode }) {
  const [lines, setLines] = useState<CartLine[]>([]);
  const [ready, setReady] = useState(false);

  const refreshAvailability = useCallback(async (saved: CartLine[]) => {
    if (saved.length === 0) return;
    const ids = [...new Set(saved.map((line) => line.id))];
    try {
      const response = await fetch(`/api/products/availability?ids=${encodeURIComponent(ids.join(','))}`, { cache: 'no-store' });
      if (!response.ok) return;
      const payload = await response.json() as { listings?: Array<{ id: string; status: string; listingState: string; availabilityStatus: string | null; countInStock: number | null }> };
      const byId = new Map((payload.listings ?? []).map((listing) => [listing.id, listing]));
      setLines((current) => current.map((line) => {
        const listing = byId.get(line.id);
        const availability = !listing || listing.status !== 'approved' || listing.listingState !== 'active'
          ? 'unavailable'
          : listing.availabilityStatus === 'sold' || listing.availabilityStatus === 'out_of_stock' || listing.countInStock === 0
            ? 'out_of_stock'
            : 'active';
        return line.availability === availability ? line : { ...line, availability };
      }));
    } catch {
      // Preserve saved selections if availability cannot be checked temporarily.
    }
  }, []);

  useEffect(() => {
    const saved = read();
    setLines(saved);
    setReady(true);
    void refreshAvailability(saved);
    const onFocus = () => void refreshAvailability(read());
    window.addEventListener('focus', onFocus);
    return () => window.removeEventListener('focus', onFocus);
  }, [refreshAvailability]);

  useEffect(() => {
    if (!ready) return;
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(lines));
    } catch {
      // Storage may be disabled or full; the cart remains usable in memory.
    }
  }, [lines, ready]);

  const add = useCallback(
    (line: Omit<CartLine, 'quantity'>, quantity = 1) => {
      const requestedQuantity = Number.isInteger(quantity)
        ? Math.max(1, Math.min(99, quantity))
        : 1;
      if (!isValidLine({ ...line, quantity: requestedQuantity })) return;
      setLines((current) => {
        const existing = current.find((item) => item.id === line.id);
        if (existing) {
          return current.map((item) =>
            item.id === line.id
              ? { ...item, quantity: Math.min(99, item.quantity + requestedQuantity), availability: 'active' }
              : item,
          );
        }
        return [...current, { ...line, quantity: requestedQuantity, availability: 'active' }];
      });
    },
    [],
  );

  const setQuantity = useCallback((id: string, quantity: number) => {
    if (!Number.isInteger(quantity)) return;
    setLines((current) =>
      quantity <= 0
        ? current.filter((item) => item.id !== id)
        : current.map((item) =>
            item.id === id && quantity > item.quantity && item.availability !== 'active'
            ? item
            : item.id === id ? { ...item, quantity: Math.min(99, quantity) } : item,
          ),
    );
  }, []);

  const remove = useCallback((id: string) => {
    setLines((current) => current.filter((item) => item.id !== id));
  }, []);

  const clear = useCallback(() => setLines([]), []);

  const value = useMemo<CartContextValue>(() => {
    const count = lines.reduce((total, item) => total + item.quantity, 0);
    const subtotal = lines.reduce(
      (total, item) => total + item.price * item.quantity,
      0,
    );
    return {
      lines,
      count,
      subtotal,
      currency: lines[0]?.currency ?? 'ETB',
      ready,
      add,
      setQuantity,
      remove,
      clear,
    };
  }, [lines, ready, add, setQuantity, remove, clear]);

  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
}

export function useCart() {
  const context = useContext(CartContext);
  if (!context) throw new Error('useCart must be used inside CartProvider');
  return context;
}
