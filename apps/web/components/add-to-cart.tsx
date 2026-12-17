'use client';

import { useEffect, useRef, useState } from 'react';
import Image from 'next/image';
import { money } from '@/lib/catalogue';
import { useCart } from '@/components/cart-provider';

type Props = {
  id: string;
  name: string;
  href: string;
  price: number;
  currency: string;
  image: string | null;
  inStock: boolean;
  stockCount: number | null;
};

export function AddToCart(props: Props) {
  const { add, lines } = useCart();
  const [quantity, setQuantity] = useState(1);
  const [justAdded, setJustAdded] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const inCart = lines.find((line) => line.id === props.id)?.quantity ?? 0;
  const remainingStock = props.stockCount == null
    ? 10
    : Math.max(0, props.stockCount - inCart);
  const max = Math.min(10, remainingStock);

  useEffect(() => {
    setQuantity((current) => Math.min(current, Math.max(1, max)));
  }, [max]);

  useEffect(() => () => {
    if (timer.current) clearTimeout(timer.current);
  }, []);

  function handleAdd() {
    if (max < 1) return;
    add(
      {
        id: props.id,
        name: props.name,
        href: props.href,
        price: props.price,
        currency: props.currency,
        image: props.image,
      },
      Math.min(quantity, max),
    );
    setJustAdded(true);
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(() => setJustAdded(false), 2200);
  }

  return (
    <div>
      <div className="flex flex-wrap items-center gap-3">
        <div className="flex h-12 items-center rounded-full border border-line bg-surface">
          <button
            type="button"
            onClick={() => setQuantity((q) => Math.max(1, q - 1))}
            disabled={quantity <= 1}
            aria-label="Decrease quantity"
            className="grid size-12 place-items-center rounded-full text-lg text-ink transition-colors hover:bg-surface-variant disabled:opacity-40"
          >
            −
          </button>
          <span className="tnum w-8 text-center text-sm font-semibold" aria-live="polite">
            {quantity}
          </span>
          <button
            type="button"
            onClick={() => setQuantity((q) => Math.min(max, q + 1))}
            disabled={quantity >= max}
            aria-label="Increase quantity"
            className="grid size-12 place-items-center rounded-full text-lg text-ink transition-colors hover:bg-surface-variant disabled:opacity-40"
          >
            +
          </button>
        </div>

        <button
          type="button"
          onClick={handleAdd}
          aria-label="Add to bag"
          disabled={!props.inStock || max < 1}
          className="h-12 min-w-[200px] flex-1 rounded-full bg-ink px-6 text-sm font-semibold text-bg transition-colors hover:bg-ink/90 active:bg-ink disabled:cursor-not-allowed disabled:bg-surface-container disabled:text-muted"
        >
          {!props.inStock
            ? 'Out of stock'
            : max < 1
              ? 'Stock limit reached'
              : `Add to bag · ${money(props.price * Math.min(quantity, max), props.currency)}`}
        </button>
      </div>

      <p className="mt-3 text-xs text-muted-2" aria-live="polite">
        {justAdded && inCart > 0 ? `Added to bag — ${inCart} in your bag. ` : null}
        {props.stockCount != null && props.stockCount > 0 && props.stockCount <= 5
          ? `Only ${props.stockCount} left from this maker.`
          : 'Adjust the quantity before adding this item to your bag.'}
      </p>
    </div>
  );
}
