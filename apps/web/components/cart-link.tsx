'use client';

import Link from 'next/link';
import { BagIcon } from '@/components/icons';
import { useCart } from '@/components/cart-provider';

export function CartLink() {
  const { count } = useCart();

  return (
    <Link
      href="/cart"
      className="relative grid size-11 place-items-center rounded-full text-ink transition-colors hover:bg-surface-variant"
      aria-label={count > 0 ? `Cart, ${count} items` : 'Cart'}
    >
      <BagIcon />
      {count > 0 && (
        <span className="tnum absolute -right-0.5 -top-0.5 grid min-w-[18px] place-items-center rounded-full bg-accent px-1 text-[10px] font-bold leading-[18px] text-on-accent">
          {count}
        </span>
      )}
    </Link>
  );
}
