'use client';

import Image from 'next/image';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { useFormStatus } from 'react-dom';
import { money } from '@/lib/catalogue';
import { useCart } from '@/components/cart-provider';
import { placeOrder } from '@/app/checkout/actions';

const fieldClass = 'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none';

function PlaceOrderButton({ label }: { label: string }) {
  const { pending } = useFormStatus();
  return <button type="submit" disabled={pending} aria-busy={pending} className="checkout-submit flex h-12 w-full items-center justify-center gap-2 rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent disabled:cursor-not-allowed disabled:opacity-60">{pending ? 'Placing order…' : label}</button>;
}

export function CheckoutForm({ error, requestId }: { error: string | null; requestId: string }) {
  const { lines, subtotal, currency, ready } = useCart();
  const [activeRequestId, setActiveRequestId] = useState(requestId);
  const checkoutFingerprint = JSON.stringify({ lines: lines.map((line) => ({ id: line.id, quantity: line.quantity })).sort((a, b) => a.id.localeCompare(b.id)), paymentMethod: 'direct' });
  useEffect(() => {
    let cancelled = false;
    const persistAttempt = async () => {
      try {
        const digest = await window.crypto.subtle.digest('SHA-256', new TextEncoder().encode(checkoutFingerprint));
        const key = Array.from(new Uint8Array(digest)).map((byte) => byte.toString(16).padStart(2, '0')).join('');
        const storageKey = `muday:checkout-attempt:${key}`;
        const stored = window.sessionStorage.getItem(storageKey);
        const valid = typeof stored === 'string' && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(stored);
        const nextId = valid ? stored : window.crypto.randomUUID?.() ?? requestId;
        if (!valid) window.sessionStorage.setItem(storageKey, nextId);
        if (!cancelled) setActiveRequestId(nextId);
      } catch { if (!cancelled) setActiveRequestId(requestId); }
    };
    void persistAttempt();
    return () => { cancelled = true; };
  }, [checkoutFingerprint, requestId]);

  if (!ready) return <div className="mt-8 grid gap-8 lg:grid-cols-[1.4fr_1fr]"><div className="space-y-4">{[0,1,2].map((i) => <div key={i} className="h-14 animate-pulse rounded-[var(--radius-sm)] bg-surface-variant" />)}</div><div className="h-72 animate-pulse rounded-[var(--radius)] bg-surface-variant" /></div>;
  if (!lines.length) return <div className="mt-10 rounded-[var(--radius)] border border-line bg-surface p-10 text-center"><h2 className="font-display text-2xl text-heading">Nothing to check out yet</h2><p className="mx-auto mt-2 max-w-sm text-sm text-muted">Your bag is empty. Pick a piece and come back to finish the order.</p><Link href="/products" className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover">Browse the catalogue</Link></div>;

  return (
    <div className="checkout-layout mt-8 grid gap-10 lg:grid-cols-[1.4fr_1fr] lg:gap-16">
      <form action={placeOrder} className="checkout-form space-y-8">
        <input type="hidden" name="lines" value={JSON.stringify(lines.map((line) => ({ id: line.id, quantity: line.quantity })))} />
        <input type="hidden" name="payment" value="direct" />
        <input type="hidden" name="requestId" value={activeRequestId} />
        {error && <p role="alert" className="rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{error}</p>}
        <section className="checkout-section" aria-labelledby="payment-heading">
          <div className="flex items-center gap-3"><span className="grid size-7 place-items-center rounded-full bg-accent text-xs font-bold text-on-accent">2</span><h2 id="payment-heading" className="text-[15px] font-semibold text-heading">Payment arrangement</h2></div>
          <div className="mt-4 rounded-[var(--radius-sm)] border border-accent bg-accent-soft px-4 py-4"><span className="block text-sm font-semibold text-heading">Arrange payment directly with the seller</span><span className="mt-1 block text-xs leading-relaxed text-muted">Muday records your order but does not collect product payments. You and the seller agree on payment and the exchange directly.</span></div>
        </section>
        <PlaceOrderButton label={`Place order · ${money(subtotal, currency)}`} />
        <p className="text-xs leading-relaxed text-muted">After placing the order, contact the seller to agree on a meeting and exchange. Muday does not provide physical delivery.</p>
      </form>
      <aside className="checkout-summary lg:sticky lg:top-36 lg:self-start"><div className="checkout-summary__card rounded-[var(--radius)] border border-line bg-surface p-5"><h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">{lines.length} {lines.length === 1 ? 'piece' : 'pieces'}</h2><ul className="mt-4 space-y-4">{lines.map((line) => <li key={line.id} className="flex gap-3"><div className="relative size-16 shrink-0 overflow-hidden rounded-[var(--radius-sm)] bg-surface-variant">{line.image ? <Image src={line.image} alt={line.name} fill sizes="64px" className="object-cover" /> : null}</div><div className="min-w-0 flex-1"><p className="line-clamp-2 text-sm font-medium text-ink">{line.name}</p><p className="tnum mt-1 text-xs text-muted">Qty {line.quantity}</p></div><p className="tnum shrink-0 text-sm font-semibold text-heading">{money(line.price * line.quantity, line.currency)}</p></li>)}</ul><dl className="mt-5 space-y-3 border-t border-line-light pt-4 text-sm"><div className="flex justify-between"><dt className="text-muted">Subtotal</dt><dd className="tnum font-medium text-ink">{money(subtotal, currency)}</dd></div><div className="flex justify-between border-t border-line-light pt-3"><dt className="font-semibold text-heading">Total</dt><dd className="tnum font-semibold text-heading">{money(subtotal, currency)}</dd></div></dl></div><Link href="/cart" className="mt-3 block text-center text-xs font-medium text-muted underline-offset-4 hover:text-accent hover:underline">Edit your bag</Link></aside>
    </div>
  );
}
