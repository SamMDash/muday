'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { useFormStatus } from 'react-dom';
import { money } from '@/lib/catalogue';
import { useCart } from '@/components/cart-provider';
import { DELIVERY_ZONES, FREE_DELIVERY_THRESHOLD, deliveryFee } from '@/lib/shop';
import { placeOrder } from '@/app/checkout/actions';


type Defaults = {
  fullName: string;
  phone: string;
  address: string;
  address2: string;
  postalCode: string;
  city: string;
  region: string;
};

type SavedAddress = {
  id: string;
  full_name: string;
  phone_number: string;
  address_line1: string;
  address_line2: string | null;
  city: string;
  state: string | null;
  postal_code: string | null;
  is_default: boolean;
};

const fieldClass =
  'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none';

function PlaceOrderButton({ label }: { label: string }) {
  const { pending } = useFormStatus();
  return (
    <button
      type="submit"
      disabled={pending}
      aria-busy={pending}
      className="checkout-submit flex h-12 w-full items-center justify-center gap-2 rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent disabled:cursor-not-allowed disabled:opacity-60"
    >
      {pending ? 'Placing order…' : label}
    </button>
  );
}

export function CheckoutForm({ defaults, addresses, error, requestId }: { defaults: Defaults; addresses: SavedAddress[]; error: string | null; requestId: string }) {
  const { lines, subtotal, currency, ready } = useCart();
  const [zone, setZone] = useState<'addis' | 'regional'>('addis');
  const [selectedAddressId, setSelectedAddressId] = useState(
    addresses.find((address) => address.is_default)?.id ?? addresses[0]?.id ?? '',
  );
  const [deliveryDetails, setDeliveryDetails] = useState(defaults);
  const [activeRequestId, setActiveRequestId] = useState(requestId);
  const checkoutFingerprint = JSON.stringify({
    lines: lines
      .map((line) => ({ id: line.id, quantity: line.quantity }))
      .sort((a, b) => a.id.localeCompare(b.id)),
    zone,
    selectedAddressId,
    deliveryDetails,
    paymentMethod: 'direct',
  });

  useEffect(() => {
    let cancelled = false;
    const persistAttempt = async () => {
      try {
        const digest = await window.crypto.subtle.digest(
          'SHA-256',
          new TextEncoder().encode(checkoutFingerprint),
        );
        const fingerprintKey = Array.from(new Uint8Array(digest))
          .map((byte) => byte.toString(16).padStart(2, '0'))
          .join('');
        const storageKey = `muday:checkout-attempt:${fingerprintKey}`;
        const stored = window.sessionStorage.getItem(storageKey);
        const isValidUuid =
          typeof stored === 'string' &&
          /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(stored);
        const nextId = isValidUuid
          ? stored
          : window.crypto.randomUUID?.() ?? requestId;
        if (!isValidUuid) {
          window.sessionStorage.setItem(storageKey, nextId);
        }
        if (!cancelled) setActiveRequestId(nextId);
      } catch {
        if (!cancelled) setActiveRequestId(requestId);
      }
    };
    void persistAttempt();
    return () => {
      cancelled = true;
    };
  }, [checkoutFingerprint, requestId]);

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
        <input type="hidden" name="payment" value="direct" />
        <input type="hidden" name="requestId" value={activeRequestId} />
        <input type="hidden" name="addressId" value={selectedAddressId} />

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

          {addresses.length > 0 && (
            <div className="mt-4">
              <label htmlFor="savedAddress" className="mb-1.5 block text-[13px] font-medium text-ink">Use a saved address</label>
              <select
                id="savedAddress"
                value={selectedAddressId}
                onChange={(event) => {
                  const id = event.target.value;
                  setSelectedAddressId(id);
                  const address = addresses.find((entry) => entry.id === id);
                  setDeliveryDetails(address ? {
                    fullName: address.full_name,
                    phone: address.phone_number,
                    address: address.address_line1,
                    address2: address.address_line2 ?? '',
                    postalCode: address.postal_code ?? '',
                    city: address.city,
                    region: address.state ?? '',
                  } : { ...defaults, address: '', address2: '', postalCode: '', region: '' });
                }}
                className={fieldClass}
              >
                {addresses.map((address) => (
                  <option key={address.id} value={address.id}>
                    {address.full_name} · {address.address_line1}, {address.city}{address.is_default ? ' · Default' : ''}
                  </option>
                ))}
                <option value="">Enter a different address</option>
              </select>
              <p className="mt-1.5 text-xs text-muted-2">You can edit the selected details before placing your order.</p>
            </div>
          )}
          <div className="mt-4 grid gap-4 sm:grid-cols-2">
            <div className="sm:col-span-2">
              <label htmlFor="fullName" className="mb-1.5 block text-[13px] font-medium text-ink">
                Full name
              </label>
              <input
                id="fullName"
                name="fullName"
                value={deliveryDetails.fullName}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, fullName: event.target.value }))}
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
                value={deliveryDetails.phone}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, phone: event.target.value }))}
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
                value={deliveryDetails.city}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, city: event.target.value }))}
                autoComplete="address-level2"
                required
                className={fieldClass}
              />
            </div>
            <div>
              <label htmlFor="region" className="mb-1.5 block text-[13px] font-medium text-ink">
                Region
              </label>
              <input
                id="region"
                name="region"
                value={deliveryDetails.region}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, region: event.target.value }))}
                autoComplete="address-level1"
                placeholder="e.g. Amhara"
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
                value={deliveryDetails.address}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, address: event.target.value }))}
                placeholder="Building, street, landmark"
                autoComplete="street-address"
                required
                className={fieldClass}
              />
            </div>
            <div>
              <label htmlFor="postalCode" className="mb-1.5 block text-[13px] font-medium text-ink">
                Postal code <span className="font-normal text-muted-2">(optional)</span>
              </label>
              <input
                id="postalCode"
                name="postalCode"
                value={deliveryDetails.postalCode}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, postalCode: event.target.value }))}
                autoComplete="postal-code"
                className={fieldClass}
              />
            </div>
            <div className="sm:col-span-2">
              <label htmlFor="address2" className="mb-1.5 block text-[13px] font-medium text-ink">
                Apartment, suite <span className="font-normal text-muted-2">(optional)</span>
              </label>
              <input
                id="address2"
                name="address2"
                value={deliveryDetails.address2}
                onChange={(event) => setDeliveryDetails((current) => ({ ...current, address2: event.target.value }))}
                autoComplete="address-line2"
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
          <div className="mt-4 rounded-[var(--radius-sm)] border border-accent bg-accent-soft px-4 py-4">
            <span className="block text-sm font-semibold text-heading">Arrange payment directly with the seller</span>
            <span className="mt-1 block text-xs leading-relaxed text-muted">
              MUDAY records your order but does not collect product payments. You and the seller agree on settlement directly.
            </span>
          </div>
        </section>

        <PlaceOrderButton label={`Place order · ${money(total, currency)}`} />

        <p className="text-xs leading-relaxed text-muted">Review your delivery details and order total before placing the order. Delivery charges shown here are based on the selected delivery area.</p>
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
