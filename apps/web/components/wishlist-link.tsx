'use client';

import Link from 'next/link';
import { HeartIcon } from '@/components/icons';
import { useWishlist } from '@/components/wishlist-provider';

export function WishlistLink() {
  const { count } = useWishlist();

  return (
    <Link
      href="/wishlist"
      className="relative hidden size-11 place-items-center rounded-full text-ink transition-colors hover:bg-surface-variant sm:grid"
      aria-label={count > 0 ? `Wishlist, ${count} items` : 'Wishlist'}
    >
      <HeartIcon />
      {count > 0 && (
        <span className="tnum absolute -right-0.5 -top-0.5 grid min-w-[18px] place-items-center rounded-full bg-accent px-1 text-[10px] font-bold leading-[18px] text-on-accent">
          {count}
        </span>
      )}
    </Link>
  );
}
