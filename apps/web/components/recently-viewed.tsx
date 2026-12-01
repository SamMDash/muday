'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { money } from '@/lib/catalogue';

const KEY = 'muday:recently-viewed';
const LIMIT = 8;

export type ViewedProduct = {
  id: string;
  name: string;
  href: string;
  price: number;
  currency: string;
  image: string | null;
};

function read(): ViewedProduct[] {
  try {
    const raw = window.localStorage.getItem(KEY);
    const parsed = raw ? (JSON.parse(raw) as unknown) : [];
    if (!Array.isArray(parsed)) return [];
    return parsed.filter(
      (entry): entry is ViewedProduct =>
        typeof entry === 'object' &&
        entry !== null &&
        typeof (entry as ViewedProduct).id === 'string' &&
        typeof (entry as ViewedProduct).name === 'string' &&
        typeof (entry as ViewedProduct).price === 'number',
    );
  } catch {
    return [];
  }
}

export function RecentlyViewed({ current }: { current: ViewedProduct }) {
  const [items, setItems] = useState<ViewedProduct[]>([]);

  useEffect(() => {
    const previous = read().filter((entry) => entry.id !== current.id);
    setItems(previous.slice(0, LIMIT));
    const next = [current, ...previous].slice(0, LIMIT);
    try {
      window.localStorage.setItem(KEY, JSON.stringify(next));
    } catch {
      // Storage unavailable: browsing history simply is not kept.
    }
  }, [current]);

  if (items.length === 0) return null;

  return (
    <section className="border-t border-line-light py-12 lg:py-14">
      <div className="container-page">
        <h2 className="font-display text-[22px] tracking-tight text-heading sm:text-[26px]">
          Continue browsing
        </h2>
        <ul className="mt-6 flex snap-x snap-mandatory gap-4 overflow-x-auto pb-2">
          {items.map((item) => (
            <li key={item.id} className="w-[150px] shrink-0 snap-start sm:w-[180px]">
              <Link href={item.href} className="group block">
                <span className="relative block aspect-[3/4] overflow-hidden rounded-[var(--radius-sm)] bg-surface-variant">
                  {item.image && (
                    <Image
                      src={item.image}
                      alt={item.name}
                      fill
                      sizes="180px"
                      className="object-cover transition-transform duration-300 group-hover:scale-[1.03]"
                    />
                  )}
                </span>
                <span className="mt-2 block truncate text-sm font-medium text-ink group-hover:text-accent">
                  {item.name}
                </span>
                <span className="tnum block text-xs text-muted">
                  {money(item.price, item.currency)}
                </span>
              </Link>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
