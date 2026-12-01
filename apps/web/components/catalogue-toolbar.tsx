'use client';

import { usePathname, useRouter, useSearchParams } from 'next/navigation';
import { useTransition } from 'react';

const SORTS = [
  { value: 'newest', label: 'Newest' },
  { value: 'price-asc', label: 'Price: low to high' },
  { value: 'price-desc', label: 'Price: high to low' },
  { value: 'rating', label: 'Best rated' },
];

export function CatalogueToolbar() {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();
  const [pending, startTransition] = useTransition();

  const sort = params.get('sort') ?? 'newest';
  const inStock = params.get('inStock') === '1';

  const update = (changes: Record<string, string | null>) => {
    const next = new URLSearchParams(params.toString());
    Object.entries(changes).forEach(([key, value]) => {
      if (value === null || value === '') next.delete(key);
      else next.set(key, value);
    });
    next.delete('page');
    const query = next.toString();
    startTransition(() => {
      router.push(query ? `${pathname}?${query}` : pathname, { scroll: false });
    });
  };

  return (
    <div
      className={`flex flex-wrap items-center justify-between gap-3 ${pending ? 'opacity-60' : ''}`}
    >
      <label className="flex items-center gap-2 text-xs text-muted">
        <input
          type="checkbox"
          checked={inStock}
          onChange={(event) => update({ inStock: event.target.checked ? '1' : null })}
          className="size-4 accent-[var(--accent)]"
        />
        In stock only
      </label>

      <label className="flex items-center gap-2 text-xs text-muted">
        Sort
        <select
          value={sort}
          onChange={(event) =>
            update({ sort: event.target.value === 'newest' ? null : event.target.value })
          }
          className="h-10 rounded-full border border-line bg-surface px-3 text-xs font-medium text-ink focus:border-accent focus:outline-none"
        >
          {SORTS.map((option) => (
            <option key={option.value} value={option.value}>
              {option.label}
            </option>
          ))}
        </select>
      </label>
    </div>
  );
}
