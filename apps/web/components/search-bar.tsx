'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { money } from '@/lib/catalogue';
import type { SuggestPayload, SuggestProduct } from '@/app/api/suggest/route';
import { SearchIcon } from '@/components/icons';

const RECENT_KEY = 'muday:recent-searches';

function readRecent(): string[] {
  if (typeof window === 'undefined') return [];
  try {
    const raw = window.localStorage.getItem(RECENT_KEY);
    const parsed = raw ? (JSON.parse(raw) as unknown) : [];
    return Array.isArray(parsed) ? parsed.filter((v): v is string => typeof v === 'string') : [];
  } catch {
    return [];
  }
}

function remember(term: string) {
  const next = [term, ...readRecent().filter((entry) => entry !== term)].slice(0, 5);
  try {
    window.localStorage.setItem(RECENT_KEY, JSON.stringify(next));
  } catch {
    // Storage is full or blocked; recent searches are a convenience only.
  }
}

type Props = {
  variant?: 'header' | 'page';
  initialTerm?: string;
  autoFocus?: boolean;
};

export function SearchBar({ variant = 'header', initialTerm = '', autoFocus = false }: Props) {
  const router = useRouter();
  const listId = useId();
  const [term, setTerm] = useState(initialTerm);
  const [open, setOpen] = useState(false);
  const [recent, setRecent] = useState<string[]>([]);
  const [results, setResults] = useState<SuggestPayload>({ products: [], crafts: [] });
  const [loading, setLoading] = useState(false);
  const [active, setActive] = useState(-1);
  const boxRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => setRecent(readRecent()), []);

  useEffect(() => {
    const query = term.trim();
    if (query.length < 2) {
      setResults({ products: [], crafts: [] });
      setLoading(false);
      return;
    }
    const controller = new AbortController();
    setLoading(true);
    const timer = setTimeout(async () => {
      try {
        const response = await fetch(`/api/suggest?q=${encodeURIComponent(query)}`, {
          signal: controller.signal,
        });
        if (!response.ok) throw new Error('suggest failed');
        setResults((await response.json()) as SuggestPayload);
      } catch {
        if (!controller.signal.aborted) setResults({ products: [], crafts: [] });
      } finally {
        if (!controller.signal.aborted) setLoading(false);
      }
    }, 180);
    return () => {
      controller.abort();
      clearTimeout(timer);
    };
  }, [term]);

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        inputRef.current?.focus();
        setOpen(true);
      }
    };
    const onClick = (event: MouseEvent) => {
      if (!boxRef.current?.contains(event.target as Node)) setOpen(false);
    };
    window.addEventListener('keydown', onKey);
    document.addEventListener('mousedown', onClick);
    return () => {
      window.removeEventListener('keydown', onKey);
      document.removeEventListener('mousedown', onClick);
    };
  }, []);

  const go = useCallback(
    (href: string) => {
      setOpen(false);
      if (term.trim().length >= 2) remember(term.trim());
      router.push(href);
    },
    [router, term],
  );

  const options: Array<{ href: string }> = [
    ...results.crafts.map((craft) => ({ href: `/products/${craft.slug}` })),
    ...results.products.map((product) => ({ href: `/product/${product.slug || product.id}` })),
    ...(term.trim().length >= 2 ? [{ href: `/search?q=${encodeURIComponent(term.trim())}` }] : []),
  ];

  const onKeyDown = (event: React.KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Escape') {
      setOpen(false);
      inputRef.current?.blur();
      return;
    }
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      setOpen(true);
      setActive((index) => Math.min(index + 1, options.length - 1));
      return;
    }
    if (event.key === 'ArrowUp') {
      event.preventDefault();
      setActive((index) => Math.max(index - 1, -1));
      return;
    }
    if (event.key === 'Enter' && active >= 0 && options[active]) {
      event.preventDefault();
      go(options[active].href);
      return;
    }
    if (event.key === 'Enter' && term.trim().length >= 2) {
      setOpen(false);
      remember(term.trim());
    }
  };

  const showRecent = term.trim().length < 2;
  const hasResults = results.products.length > 0 || results.crafts.length > 0;
  const panelOpen = open && (showRecent ? recent.length > 0 : true);
  const isPage = variant === 'page';

  return (
    <div ref={boxRef} className={isPage ? 'relative w-full' : 'relative hidden flex-1 md:block'}>
      <form
        role="search"
        action="/search"
        onSubmit={() => {
          if (term.trim().length >= 2) remember(term.trim());
          setOpen(false);
        }}
      >
        <label htmlFor={`${listId}-input`} className="sr-only">
          Search products
        </label>
        <SearchIcon className="pointer-events-none absolute left-4 top-1/2 size-4 -translate-y-1/2 text-muted-2" />
        <input
          ref={inputRef}
          id={`${listId}-input`}
          name="q"
          type="search"
          autoComplete="off"
          autoFocus={autoFocus}
          value={term}
          role="combobox"
          aria-expanded={panelOpen}
          aria-controls={listId}
          aria-autocomplete="list"
          aria-activedescendant={active >= 0 ? `${listId}-${active}` : undefined}
          placeholder="Search habesha dresses, chiffon, leather…"
          onChange={(event) => {
            setTerm(event.target.value);
            setActive(-1);
            setOpen(true);
          }}
          onFocus={() => setOpen(true)}
          onKeyDown={onKeyDown}
          className={`w-full rounded-full border border-line bg-surface pl-11 text-ink placeholder:text-muted-2 transition-colors hover:border-muted-2/60 focus:border-accent focus:outline-none focus:ring-2 focus:ring-accent/15 shadow-[var(--shadow-1)] ${isPage ? 'h-14 pr-28 text-base' : 'h-11 pr-4 text-sm'}`}
        />
        {isPage ? (
          <button
            type="submit"
            className="absolute right-1.5 top-1/2 h-11 -translate-y-1/2 rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover"
          >
            Search
          </button>
        ) : (
          <kbd className="pointer-events-none absolute right-3 top-1/2 hidden -translate-y-1/2 rounded border border-line bg-surface-variant px-1.5 py-0.5 text-[10px] font-medium text-muted-2 lg:block">
            ⌘K
          </kbd>
        )}
      </form>

      {panelOpen && (
        <div
          id={listId}
          role="listbox"
          aria-label="Search suggestions"
          className="absolute inset-x-0 top-[calc(100%+8px)] z-50 overflow-hidden rounded-[var(--radius)] border border-line bg-surface shadow-[var(--shadow-lg)]"
        >
          {showRecent ? (
            <div className="p-2">
              <p className="px-3 py-2 text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-2">
                Recent searches
              </p>
              {recent.map((entry) => (
                <button
                  key={entry}
                  type="button"
                  onClick={() => {
                    setTerm(entry);
                    go(`/search?q=${encodeURIComponent(entry)}`);
                  }}
                  className="flex w-full items-center gap-3 rounded-[var(--radius-sm)] px-3 py-2 text-left text-sm text-ink hover:bg-surface-variant"
                >
                  <SearchIcon className="size-4 text-muted-2" />
                  {entry}
                </button>
              ))}
            </div>
          ) : (
            <>
              {loading && !hasResults && (
                <p role="status" className="px-4 py-3 text-sm text-muted">
                  Looking through the market…
                </p>
              )}
              {results.crafts.length > 0 && (
                <div className="border-b border-line-light p-2">
                  {results.crafts.map((craft, index) => (
                    <Link
                      key={craft.slug}
                      id={`${listId}-${index}`}
                      href={`/products/${craft.slug}`}
                      role="option"
                      aria-selected={active === index}
                      onClick={() => setOpen(false)}
                      className={`flex items-center justify-between rounded-[var(--radius-sm)] px-3 py-2 text-sm text-ink ${active === index ? 'bg-surface-variant' : 'hover:bg-surface-variant'}`}
                    >
                      <span>
                        Shop <strong className="font-semibold">{craft.label}</strong>
                      </span>
                      <span className="text-xs text-muted-2">Craft</span>
                    </Link>
                  ))}
                </div>
              )}
              {results.products.length > 0 && (
                <div className="p-2">
                  {results.products.map((product, index) => {
                    const optionIndex = results.crafts.length + index;
                    return (
                      <ProductRow
                        key={product.id}
                        product={product}
                        id={`${listId}-${optionIndex}`}
                        active={active === optionIndex}
                        onClick={() => go(`/product/${product.slug || product.id}`)}
                        onHover={() => setActive(optionIndex)}
                      />
                    );
                  })}
                </div>
              )}
              {!loading && !hasResults && (
                <p className="px-4 py-4 text-sm text-muted">
                  Nothing matched “{term.trim()}”. Try a craft name such as habesha or
                  leather.
                </p>
              )}
              {hasResults && (
                <button
                  type="button"
                  onClick={() => go(`/search?q=${encodeURIComponent(term.trim())}`)}
                  className="flex w-full items-center justify-between border-t border-line-light px-4 py-3 text-sm font-semibold text-accent hover:bg-surface-variant"
                >
                  See all results for “{term.trim()}”
                  <span aria-hidden="true">→</span>
                </button>
              )}
            </>
          )}
        </div>
      )}
    </div>
  );
}

function ProductRow({
  product,
  id,
  active,
  onClick,
  onHover,
}: {
  product: SuggestProduct;
  id: string;
  active: boolean;
  onClick: () => void;
  onHover: () => void;
}) {
  return (
    <Link
      id={id}
      href={`/product/${product.slug || product.id}`}
      role="option"
      aria-selected={active}
      onClick={onClick}
      onMouseEnter={onHover}
      className={`flex items-center gap-3 rounded-[var(--radius-sm)] p-2 ${active ? 'bg-surface-variant' : 'hover:bg-surface-variant'}`}
    >
      <span className="relative size-11 shrink-0 overflow-hidden rounded-[6px] bg-surface-variant">
        {product.image && (
          <Image src={product.image} alt="" fill sizes="44px" className="object-cover" />
        )}
      </span>
      <span className="min-w-0 flex-1">
        <span className="block truncate text-sm font-medium text-ink">{product.name}</span>
        <span className="tnum block text-xs text-muted">
          {money(product.price, product.currency)}
        </span>
      </span>
    </Link>
  );
}
