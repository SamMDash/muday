'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useState } from 'react';
import { money } from '@/lib/catalogue';
import { useCart } from '@/components/cart-provider';
import { DELIVERY_ZONES, FREE_DELIVERY_THRESHOLD, deliveryFee } from '@/lib/shop';
import { placeOrder } from '@/app/checkout/actions';
import { CheckIcon, ShieldIcon, TruckIcon } from '@/components/icons';

type Defaults = {
  fullName: string;
  phone: string;
  address: string;
  city: string;
};

const fieldClass =
  'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none';

export function CheckoutForm({ defaults, error }: { defaults: Defaults; error: string | null }) {
  const { lines, subtotal, currency, ready } = useCart();
  const [zone, setZone] = useState<'addis' | 'regional'>('addis');
  const [payment, setPayment] = useState<'cod' | 'bank_transfer'>('cod');

  if (!ready) {
    return (
      <div className="mt-8 grid gap-8 lg:grid-cols-[1.4fr_1fr]">
        <div className="space-y-4">
          {[0, 1, 2].map((i) => (
            <div key={i} className="h-14 animate-pulse rounded-[var(--radius-sm)] bg-surface-variant" />
          ))}
        </div>
        <div className="h-72 animate-pulse rounded-[var(--radius)] bg-surface-variant" />
      </div>
    );
  }

  if (lines.length === 0) {
    return (
      <div className="mt-10 rounded-[var(--radius)] border border-line bg-surface p-10 text-center">
        <h2 className="font-display text-2xl text-heading">Nothing to check out yet</h2>
        <p className="mx-auto mt-2 max-w-sm text-sm text-muted">
          Your bag is empty. Pick a piece and come back to finish the order.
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

  const fee = deliveryFee(subtotal, zone);
  const total = subtotal + fee;
  const toFreeDelivery = FREE_DELIVERY_THRESHOLD - subtotal;

  return (
    <div className="checkout-layout mt-8 grid gap-10 lg:grid-cols-[1.4fr_1fr] lg:gap-16">
      <form action={placeOrder} className="checkout-form space-y-8">
        <input
          type="hidden"
          name="lines"
          value={JSON.stringify(lines.map((line) => ({ id: line.id, quantity: line.quantity })))}
        />
        <input type="hidden" name="zone" value={zone} />

        {error && (
          <p
            role="alert"
            className="rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger"
          >
            {error}
          </p>
        )}

        <section className="checkout-section" aria-labelledby="delivery-heading">
          <div className="flex items-center gap-3">
            <span className="grid size-7 place-items-center rounded-full bg-accent text-xs font-bold text-on-accent">
              1
            </span>
            <h2 id="delivery-heading" className="text-[15px] font-semibold text-heading">
              Delivery details
            </h2>
          </div>

          <div className="mt-4 grid gap-4 sm:grid-cols-2">
            <div className="sm:col-span-2">
              <label htmlFor="fullName" className="mb-1.5 block text-[13px] font-medium text-ink">
                Full name
              </label>
              <input
                id="fullName"
                name="fullName"
                defaultValue={defaults.fullName}
                autoComplete="name"
                required
                className={fieldClass}
              />
            </div>
            <div>
              <label htmlFor="phone" className="mb-1.5 block text-[13px] font-medium text-ink">
                Phone
              </label>
              <input
                id="phone"
                name="phone"
                type="tel"
                defaultValue={defaults.phone}
                placeholder="+251 9xx xxx xxx"
                autoComplete="tel"
                required
                className={fieldClass}
              />
            </div>
            <div>
              <label htmlFor="city" className="mb-1.5 block text-[13px] font-medium text-ink">
                City
              </label>
              <input
                id="city"
                name="city"
                defaultValue={defaults.city}
                autoComplete="address-level2"
                required
                className={fieldClass}
              />
            </div>
            <div className="sm:col-span-2">
              <label htmlFor="address" className="mb-1.5 block text-[13px] font-medium text-ink">
                Street address
              </label>
              <input
                id="address"
                name="address"
                defaultValue={defaults.address}
                placeholder="Building, street, landmark"
                autoComplete="street-address"
                required
                className={fieldClass}
              />
            </div>
            <div className="sm:col-span-2">
              <label htmlFor="notes" className="mb-1.5 block text-[13px] font-medium text-ink">
                Delivery notes <span className="font-normal text-muted-2">(optional)</span>
              </label>
              <input
                id="notes"
                name="notes"
                placeholder="Gate code, best time to call"
                className={fieldClass}
              />
            </div>
          </div>
        </section>

        <section className="checkout-section" aria-labelledby="zone-heading">
          <div className="flex items-center gap-3">
            <span className="grid size-7 place-items-center rounded-full bg-accent text-xs font-bold text-on-accent">
              2
            </span>
            <h2 id="zone-heading" className="text-[15px] font-semibold text-heading">
              Delivery area
            </h2>
          </div>
          <div className="mt-4 grid gap-3 sm:grid-cols-2">
            {DELIVERY_ZONES.map((entry) => (
              <label
                key={entry.value}
                className={`flex cursor-pointer items-center justify-between gap-3 rounded-[var(--radius-sm)] border px-4 py-3.5 text-sm transition-colors ${
                  zone === entry.value
                    ? 'border-accent bg-accent-soft text-ink'
                    : 'border-line bg-surface text-ink hover:border-ink/40'
                }`}
              >
                <span className="flex items-center gap-2.5">
                  <input
                    type="radio"
                    name="zoneChoice"
                    value={entry.value}
                    checked={zone === entry.value}
                    onChange={() => setZone(entry.value)}
                    className="accent-[var(--accent)]"
                  />
                  {entry.label}
                </span>
                <span className="tnum text-muted">
                  {subtotal >= FREE_DELIVERY_THRESHOLD ? 'Free' : money(entry.fee, currency)}
                </span>
              </label>
            ))}
          </div>
          {toFreeDelivery > 0 && (
            <p className="mt-3 text-xs text-muted">
              Add {money(toFreeDelivery, currency)} more for free delivery.
            </p>
          )}
        </section>

        <section className="checkout-section" aria-labelledby="payment-heading">
          <div className="flex items-center gap-3">
            <span className="grid size-7 place-items-center rounded-full bg-accent text-xs font-bold text-on-accent">
              3
            </span>
            <h2 id="payment-heading" className="text-[15px] font-semibold text-heading">
              Payment
            </h2>
          </div>
          <div className="mt-4 space-y-3">
            {[
              {
                value: 'cod' as const,
                label: 'Cash on delivery',
                hint: 'Pay the courier when your order arrives.',
              },
              {
                value: 'bank_transfer' as const,
                label: 'Bank transfer',
                hint: 'We email account details right after you order.',
              },
            ].map((option) => (
              <label
                key={option.value}
                className={`flex cursor-pointer items-start gap-3 rounded-[var(--radius-sm)] border px-4 py-3.5 transition-colors ${
                  payment === option.value
                    ? 'border-accent bg-accent-soft'
                    : 'border-line bg-surface hover:border-ink/40'
                }`}
              >
                <input
                  type="radio"
                  name="payment"
                  value={option.value}
                  checked={payment === option.value}
                  onChange={() => setPayment(option.value)}
                  className="mt-0.5 accent-[var(--accent)]"
                />
                <span>
                  <span className="block text-sm font-medium text-ink">{option.label}</span>
                  <span className="mt-0.5 block text-xs text-muted">{option.hint}</span>
                </span>
              </label>
            ))}
            <label className="flex cursor-not-allowed items-start gap-3 rounded-[var(--radius-sm)] border border-dashed border-line px-4 py-3.5 opacity-60">
              <input type="radio" disabled className="mt-0.5" />
              <span>
                <span className="block text-sm font-medium text-ink">Card</span>
                <span className="mt-0.5 block text-xs text-muted">
                  Card checkout is available in the MUDAY mobile app.
                </span>
              </span>
            </label>
          </div>
        </section>

        <button
          type="submit"
          className="checkout-submit flex h-12 w-full items-center justify-center gap-2 rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed"
        >
          Place order · {money(total, currency)}
        </button>

        <ul className="grid gap-2 text-xs text-muted sm:grid-cols-3">
          <li className="flex items-center gap-2">
            <TruckIcon className="size-4 text-accent" /> 2–4 day delivery
          </li>
          <li className="flex items-center gap-2">
            <ShieldIcon className="size-4 text-accent" /> Verified sellers only
          </li>
          <li className="flex items-center gap-2">
            <CheckIcon className="size-4 text-accent" /> Free returns in 7 days
          </li>
        </ul>
      </form>

      <aside className="checkout-summary lg:sticky lg:top-36 lg:self-start">
        <div className="checkout-summary__card rounded-[var(--radius)] border border-line bg-surface p-5">
          <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
            {lines.length} {lines.length === 1 ? 'piece' : 'pieces'}
          </h2>
          <ul className="mt-4 space-y-4">
            {lines.map((line) => (
              <li key={line.id} className="flex gap-3">
                <div className="relative size-16 shrink-0 overflow-hidden rounded-[var(--radius-sm)] bg-surface-variant">
                  {line.image ? (
                    <Image src={line.image} alt={line.name} fill sizes="64px" className="object-cover" />
                  ) : null}
                </div>
                <div className="min-w-0 flex-1">
                  <p className="line-clamp-2 text-sm font-medium text-ink">{line.name}</p>
                  <p className="tnum mt-1 text-xs text-muted">Qty {line.quantity}</p>
                </div>
                <p className="tnum shrink-0 text-sm font-semibold text-heading">
                  {money(line.price * line.quantity, line.currency)}
                </p>
              </li>
            ))}
          </ul>

          <dl className="mt-5 space-y-3 border-t border-line-light pt-4 text-sm">
            <div className="flex justify-between">
              <dt className="text-muted">Subtotal</dt>
              <dd className="tnum font-medium text-ink">{money(subtotal, currency)}</dd>
            </div>
            <div className="flex justify-between">
              <dt className="text-muted">Delivery</dt>
              <dd className="tnum font-medium text-ink">
                {fee === 0 ? 'Free' : money(fee, currency)}
              </dd>
            </div>
            <div className="flex justify-between border-t border-line-light pt-3">
              <dt className="font-semibold text-heading">Total</dt>
              <dd className="tnum font-semibold text-heading">{money(total, currency)}</dd>
            </div>
          </dl>
        </div>
        <Link
          href="/cart"
          className="mt-3 block text-center text-xs font-medium text-muted underline-offset-4 hover:text-accent hover:underline"
        >
          Edit your bag
        </Link>
      </aside>
    </div>
  );
}
