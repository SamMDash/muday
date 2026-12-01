'use client';

import { usePathname, useRouter, useSearchParams } from 'next/navigation';
import { useEffect, useState, useTransition } from 'react';

const SORTS = [
  { value: 'newest', label: 'Newest' },
  { value: 'price-asc', label: 'Price: low to high' },
  { value: 'price-desc', label: 'Price: high to low' },
  { value: 'rating', label: 'Best rated' },
];

const PRICE_BANDS = [
  { label: 'Under 2,000', min: null, max: '2000' },
  { label: '2,000 – 5,000', min: '2000', max: '5000' },
  { label: '5,000 – 12,000', min: '5000', max: '12000' },
  { label: 'Over 12,000', min: '12000', max: null },
];

export function CatalogueFilters() {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();
  const [pending, startTransition] = useTransition();
  const [open, setOpen] = useState(false);

  const sort = params.get('sort') ?? 'newest';
  const inStock = params.get('inStock') === '1';
  const min = params.get('minPrice') ?? '';
  const max = params.get('maxPrice') ?? '';
  const [draftMin, setDraftMin] = useState(min);
  const [draftMax, setDraftMax] = useState(max);

  useEffect(() => {
    setDraftMin(min);
    setDraftMax(max);
  }, [min, max]);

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

  const applyPrice = () => {
    update({ minPrice: draftMin.trim() || null, maxPrice: draftMax.trim() || null });
    setOpen(false);
  };

  const activeChips: Array<{ label: string; clear: () => void }> = [];
  if (inStock) activeChips.push({ label: 'In stock', clear: () => update({ inStock: null }) });
  if (min || max) {
    const band = PRICE_BANDS.find((entry) => (entry.min ?? '') === min && (entry.max ?? '') === max);
    activeChips.push({
      label: band
        ? band.label
        : `ETB ${min ? Number(min).toLocaleString() : '0'} – ${max ? Number(max).toLocaleString() : 'any'}`,
      clear: () => update({ minPrice: null, maxPrice: null }),
    });
  }
  if (sort !== 'newest') {
    activeChips.push({
      label: SORTS.find((entry) => entry.value === sort)?.label ?? 'Sorted',
      clear: () => update({ sort: null }),
    });
  }

  return (
    <div className={`space-y-3 ${pending ? 'opacity-60' : ''}`}>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => setOpen((value) => !value)}
            aria-expanded={open}
            className={`inline-flex h-10 items-center gap-2 rounded-full border px-4 text-xs font-semibold transition-colors ${
              open || min || max || inStock
                ? 'border-accent bg-accent-soft text-accent'
                : 'border-line bg-surface text-ink hover:border-muted-2/60'
            }`}
          >
            <FilterIcon />
            Filters
            {activeChips.length > 0 && (
              <span className="tnum grid size-5 place-items-center rounded-full bg-accent text-[10px] font-bold text-on-accent">
                {activeChips.length}
              </span>
            )}
          </button>

          {activeChips.map((chip) => (
            <button
              key={chip.label}
              type="button"
              onClick={chip.clear}
              className="inline-flex h-10 items-center gap-2 rounded-full border border-line bg-surface pl-3 pr-2 text-xs font-medium text-ink hover:border-ink/40"
            >
              {chip.label}
              <span aria-hidden="true" className="grid size-5 place-items-center rounded-full bg-surface-variant text-muted">
                ×
              </span>
            </button>
          ))}
        </div>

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

      {open && (
        <div className="grid gap-5 rounded-[var(--radius)] border border-line bg-surface p-5 sm:grid-cols-2">
          <fieldset>
            <legend className="text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-2">
              Availability
            </legend>
            <label className="mt-3 flex items-center gap-2 text-sm text-ink">
              <input
                type="checkbox"
                checked={inStock}
                onChange={(event) => update({ inStock: event.target.checked ? '1' : null })}
                className="size-4 accent-[var(--accent)]"
              />
              In stock · ready to ship today
            </label>
          </fieldset>

          <fieldset>
            <legend className="text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-2">
              Price (ETB)
            </legend>
            <div className="mt-3 flex flex-wrap gap-1.5">
              {PRICE_BANDS.map((band) => {
                const active = (band.min ?? '') === min && (band.max ?? '') === max;
                return (
                  <button
                    key={band.label}
                    type="button"
                    onClick={() =>
                      update({ minPrice: band.min, maxPrice: band.max })
                    }
                    className={`rounded-full border px-3 py-1.5 text-xs transition-colors ${
                      active
                        ? 'border-accent bg-accent text-on-accent'
                        : 'border-line bg-bg text-ink hover:border-accent'
                    }`}
                  >
                    {band.label}
                  </button>
                );
              })}
            </div>
            <div className="mt-3 flex items-center gap-2">
              <label className="flex-1">
                <span className="sr-only">Minimum price</span>
                <input
                  inputMode="numeric"
                  value={draftMin}
                  onChange={(event) => setDraftMin(event.target.value.replace(/\D/g, ''))}
                  placeholder="Min"
                  className="tnum h-10 w-full rounded-[var(--radius-sm)] border border-line bg-bg px-3 text-sm text-ink focus:border-accent focus:outline-none"
                />
              </label>
              <span className="text-muted-2">–</span>
              <label className="flex-1">
                <span className="sr-only">Maximum price</span>
                <input
                  inputMode="numeric"
                  value={draftMax}
                  onChange={(event) => setDraftMax(event.target.value.replace(/\D/g, ''))}
                  onKeyDown={(event) => {
                    if (event.key === 'Enter') applyPrice();
                  }}
                  placeholder="Max"
                  className="tnum h-10 w-full rounded-[var(--radius-sm)] border border-line bg-bg px-3 text-sm text-ink focus:border-accent focus:outline-none"
                />
              </label>
              <button
                type="button"
                onClick={applyPrice}
                className="h-10 rounded-full bg-ink px-4 text-xs font-semibold text-bg hover:bg-ink/85"
              >
                Apply
              </button>
            </div>
          </fieldset>
        </div>
      )}
    </div>
  );
}

function FilterIcon() {
  return (
    <svg
      className="size-4"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.75"
      strokeLinecap="round"
      aria-hidden="true"
    >
      <path d="M4 7h16M7 12h10M10 17h4" />
    </svg>
  );
}
