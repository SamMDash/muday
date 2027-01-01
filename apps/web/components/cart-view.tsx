'use client';

import Image from 'next/image';
import Link from 'next/link';
import { money } from '@/lib/catalogue';
import { useCart } from '@/components/cart-provider';
import { useWishlist } from '@/components/wishlist-provider';
import { ArrowIcon } from '@/components/icons';

export function CartView() {
  const { lines, count, subtotal, currency, setQuantity, remove, ready } = useCart();
  const { has: isWishlisted, toggle: toggleWishlist } = useWishlist();

  if (!ready) {
    return (
      <div className="container-page py-14">
        <div className="h-8 w-48 animate-pulse rounded bg-surface-variant" />
        <div className="mt-8 space-y-4">
          {[0, 1].map((i) => (
            <div key={i} className="h-28 animate-pulse rounded-[var(--radius)] bg-surface-variant" />
          ))}
        </div>
      </div>
    );
  }

  if (lines.length === 0) {
    return (
      <div className="container-page py-20 text-center">
        <h1 className="font-display text-[30px] tracking-tight text-heading">Your bag is empty</h1>
        <p className="mx-auto mt-3 max-w-sm text-sm leading-relaxed text-muted">
          Nothing in here yet. Start with the pieces our makers just finished.
        </p>
        <Link
          href="/products"
          className="mt-7 inline-flex h-12 items-center gap-2 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
        >
          Browse the catalogue <ArrowIcon className="size-4" />
        </Link>
      </div>
    );
  }

  return (
    <div className="container-page cart-page py-10 lg:py-14">
      <div className="cart-page__heading"><p className="cart-eyebrow">MUDAY · YOUR SELECTION</p><h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">Your bag</h1><p className="mt-2 max-w-xl text-sm leading-relaxed text-muted">Review each piece, adjust quantities, or save something for another time.</p></div>
      <p className="tnum mt-1 text-sm text-muted">
        {count} {count === 1 ? 'piece' : 'pieces'}
      </p>

      <div className="cart-layout mt-8 grid gap-10 lg:grid-cols-[1.4fr_1fr] lg:gap-16">
        <ul className="cart-lines divide-y divide-line-light border-y border-line-light">
          {lines.map((line) => (
            <li key={line.id} className="cart-line flex gap-4 py-5">
              <Link
                href={line.href}
                className="cart-line__image relative size-24 shrink-0 overflow-hidden rounded-[var(--radius-sm)] bg-surface-variant ring-1 ring-inset ring-line-light"
              >
                {line.image ? (
                  <Image src={line.image} alt={line.name} fill sizes="96px" className="object-cover" />
                ) : null}
              </Link>

              <div className="flex min-w-0 flex-1 flex-col gap-2">
                <div className="flex items-start justify-between gap-3">
                  <Link href={line.href} className="text-sm font-medium text-ink hover:text-accent">
                    {line.name}
                  </Link>
                  <p className="tnum shrink-0 text-sm font-semibold text-heading">
                    {money(line.price * line.quantity, line.currency)}
                  </p>
                </div>

                {line.availability === 'unavailable' || line.availability === 'out_of_stock' ? (
                  <p className="text-xs font-medium text-danger" role="status">
                    {line.availability === 'unavailable'
                      ? 'This listing is paused, under review, or no longer available. Your saved item is kept here.'
                      : 'This listing is sold or out of stock. Your saved item is kept here.'}
                  </p>
                ) : line.availability === 'unknown' || !line.availability ? (
                  <p className="text-xs text-muted" role="status">Checking current listing availability…</p>
                ) : null}

                <div className="mt-auto flex items-center gap-3">
                  <div className="cart-quantity flex h-10 items-center rounded-full border border-line" aria-label={`Quantity for ${line.name}`}>
                    <button
                      type="button"
                      onClick={() => setQuantity(line.id, line.quantity - 1)}
                      aria-label={`Decrease quantity of ${line.name}`}
                      className="grid size-10 place-items-center rounded-full text-ink hover:bg-surface-variant"
                    >
                      −
                    </button>
                    <span className="tnum w-7 text-center text-sm">{line.quantity}</span>
                    <button
                      type="button"
                      onClick={() => setQuantity(line.id, line.quantity + 1)}
                      aria-label={`Increase quantity of ${line.name}`}
                      disabled={line.availability !== 'active'}
                      className="grid size-10 place-items-center rounded-full text-ink hover:bg-surface-variant disabled:cursor-not-allowed disabled:opacity-35"
                    >
                      +
                    </button>
                  </div>
                  <button
                    type="button"
                    onClick={() => remove(line.id)}
                    aria-label={`Remove ${line.name} from your bag`}
                    className="text-xs text-muted underline-offset-4 hover:text-danger hover:underline"
                  >
                    Remove
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      if (!isWishlisted(line.id)) {
                        toggleWishlist({
                          id: line.id,
                          name: line.name,
                          href: line.href,
                          price: line.price,
                          currency: line.currency,
                          image: line.image,
                        });
                      }
                      remove(line.id);
                    }}
                    aria-label={`Save ${line.name} for later`}
                    className="text-xs font-medium text-accent underline-offset-4 hover:underline"
                  >
                    {isWishlisted(line.id) ? 'Already saved · remove from bag' : 'Save for later'}
                  </button>
                </div>
              </div>
            </li>
          ))}
        </ul>

        <aside className="cart-summary lg:sticky lg:top-36 lg:self-start">
          <div className="cart-summary__card rounded-[var(--radius)] border border-line bg-surface p-5">
            <h2 className="font-display text-xl tracking-tight text-heading">
              Summary
            </h2>
            <dl className="mt-4 space-y-3 text-sm">
              <div className="flex justify-between">
                <dt className="text-muted">Subtotal</dt>
                <dd className="tnum font-medium text-ink">{money(subtotal, currency)}</dd>
              </div>
              <div className="flex justify-between">
                <dt className="text-muted">Delivery</dt>
                <dd className="text-ink">Calculated at checkout</dd>
              </div>
              <div className="flex justify-between border-t border-line-light pt-3">
                <dt className="font-semibold text-heading">Items subtotal</dt>
                <dd className="tnum font-semibold text-heading">{money(subtotal, currency)}</dd>
              </div>
            </dl>

            <Link
              href="/checkout"
              className="cart-checkout-button mt-5 flex h-12 items-center justify-center gap-2 rounded-full bg-accent text-sm font-semibold text-on-accent hover:bg-accent-hover"
            >
              Continue to checkout <ArrowIcon className="size-4" />
            </Link>
            <p className="mt-3 text-center text-xs leading-relaxed text-muted-2">
              Delivery charges are calculated from your delivery area at checkout. Pay by cash on delivery or bank transfer.
            </p>
          </div>
        </aside>
      </div>
    </div>
  );
}
