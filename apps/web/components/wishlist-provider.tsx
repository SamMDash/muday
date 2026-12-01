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

function readStored(): WishLine[] {
  if (typeof window === 'undefined') return [];
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw);
    if (!Array.isArray(parsed)) return [];
    return parsed.filter(
      (line): line is WishLine =>
        line && typeof line.id === 'string' && typeof line.name === 'string',
    );
  } catch {
    return [];
  }
}

export function WishlistProvider({ children }: { children: React.ReactNode }) {
  const [items, setItems] = useState<WishLine[]>([]);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    setItems(readStored());
    setReady(true);
  }, []);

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
    setItems((current) =>
      current.some((item) => item.id === line.id)
        ? current.filter((item) => item.id !== line.id)
        : [{ ...line, addedAt: Date.now() }, ...current],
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
