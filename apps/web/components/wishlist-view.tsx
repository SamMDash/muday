'use client';

import Image from 'next/image';
import Link from 'next/link';
import { money } from '@/lib/catalogue';
import { useCart } from '@/components/cart-provider';
import { useWishlist } from '@/components/wishlist-provider';
import { HeartIcon, TrashIcon } from '@/components/icons';

export function WishlistView() {
  const { items, ready, remove } = useWishlist();
  const { add } = useCart();

  if (!ready) {
    return (
      <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {[0, 1, 2].map((i) => (
          <div key={i} className="h-72 animate-pulse rounded-[var(--radius)] bg-surface-variant" />
        ))}
      </div>
    );
  }

  if (items.length === 0) {
    return (
      <div className="mt-10 rounded-[var(--radius)] border border-line bg-surface p-12 text-center">
        <HeartIcon className="mx-auto size-8 text-muted-2" />
        <h2 className="mt-4 font-display text-2xl text-heading">Nothing saved yet</h2>
        <p className="mx-auto mt-2 max-w-sm text-sm text-muted">
          Tap the heart on any piece to keep it here while you decide.
        </p>
        <Link
          href="/products"
          className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
        >
          Browse the catalogue
        </Link>
      </div>
    );
  }

  return (
    <ul aria-label="Saved products" className="mt-8 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
      {items.map((item) => (
        <li key={item.id} className="group overflow-hidden rounded-[var(--radius)] border border-line bg-surface transition-shadow hover:shadow-[0_12px_36px_rgba(45,31,20,0.08)]">
          <div className="relative aspect-[4/5] bg-surface-variant">
            <Link href={item.href} aria-label={item.name} className="absolute inset-0">
              {item.image ? (
                <Image src={item.image} alt={item.name} fill sizes="(max-width: 768px) 50vw, 33vw" className="object-cover transition-transform duration-500 group-hover:scale-[1.025]" />
              ) : (
                <span className="grid h-full place-items-center text-xs text-muted">No image</span>
              )}
            </Link>
            <button
              type="button"
              onClick={() => remove(item.id)}
              aria-label={`Remove ${item.name} from wishlist`}
              className="absolute right-3 top-3 grid size-9 place-items-center rounded-full border border-line-light bg-bg/90 text-ink shadow-sm backdrop-blur hover:bg-surface"
            >
              <TrashIcon />
            </button>
          </div>
          <div className="p-4">
            <Link href={item.href} className="line-clamp-2 text-sm font-medium text-ink hover:text-accent">
              {item.name}
            </Link>
            <p className="tnum mt-1.5 text-sm font-semibold text-heading">
              {money(item.price, item.currency)}
            </p>
            {item.availability === 'unavailable' || item.availability === 'out_of_stock' ? (
              <p className="mt-2 text-xs font-medium text-danger" role="status">
                {item.availability === 'unavailable'
                  ? 'Listing paused, under review, or removed. Kept in your wishlist.'
                  : 'Sold or out of stock. Kept in your wishlist.'}
              </p>
            ) : item.availability === 'unknown' || !item.availability ? (
              <p className="mt-2 text-xs text-muted" role="status">Checking listing availability…</p>
            ) : null}
            <button
              type="button"
              disabled={item.availability !== 'active'}
              onClick={() => {
                if (item.availability !== 'active') return;
                add({
                  id: item.id,
                  name: item.name,
                  href: item.href,
                  price: item.price,
                  currency: item.currency,
                  image: item.image,
                });
                remove(item.id);
              }}
              className="mt-3 h-10 w-full rounded-full bg-accent text-xs font-semibold text-on-accent hover:bg-accent-hover disabled:cursor-not-allowed disabled:bg-surface-container disabled:text-muted"
            >
              {item.availability === 'active' ? 'Move to bag' : 'Unavailable to move'}
            </button>
          </div>
        </li>
      ))}
    </ul>
  );
}
