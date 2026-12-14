import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { notFound, redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ClearCartOnMount } from '@/components/clear-cart';
import { money } from '@/lib/catalogue';
import {
  STATUS_STEPS,
  formatDateTime,
  parseOrderItems,
  statusIndex,
  statusTone,
} from '@/lib/orders';
import { ORDER_STATUS_LABELS } from '@/lib/shop';
import { cancelOrder } from '../actions';
import { canAccessFullBuyerExperience } from '@/lib/membership';
import { CheckIcon, TruckIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'Order details',
  robots: { index: false, follow: false },
};

const STEP_LABELS = ['Order placed', 'Preparing', 'On the way', 'Delivered'];

export default async function OrderDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ placed?: string; cancelled?: string; error?: string }>;
}) {
  const { id } = await params;
  const { placed, cancelled, error } = await searchParams;

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect(`/login?next=/orders/${id}`);
  if (!(await canAccessFullBuyerExperience(supabase, user.id))) {
    redirect('/membership-required');
  }

  const { data: order } = await supabase
    .from('orders')
    .select(
      'id, order_items, shipping_address, total_price, tax_price, currency, status, is_paid, payment_method, tracking_number, created_at',
    )
    .eq('id', id)
    .eq('user_id', user.id)
    .maybeSingle();

  if (!order) notFound();

  const [{ data: address }, { data: fulfillments }] = await Promise.all([
    supabase
      .from('addresses')
      .select('full_name, phone_number, address_line1, address_line2, city, state, postal_code, country')
      .eq('user_id', user.id)
      .eq('is_default', true)
      .maybeSingle(),
    supabase
      .from('order_fulfillments')
      .select('id, status, tracking_number, shipping_carrier, shipped_at, delivered_at, created_at')
      .eq('order_id', order.id)
      .order('created_at', { ascending: true }),
  ]);

  const shippingAddress = (
    order.shipping_address && typeof order.shipping_address === 'object'
      ? order.shipping_address
      : address
  ) as {
    full_name?: string | null;
    phone_number?: string | null;
    address_line1?: string | null;
    address_line2?: string | null;
    postal_code?: string | null;
    delivery_notes?: string | null;
    city?: string | null;
    state?: string | null;
    country?: string | null;
  } | null;

  const items = parseOrderItems(order.order_items);
  const subtotal = items.reduce((total, item) => total + item.price * item.qty, 0);
  const tax = Math.max(0, Number(order.tax_price ?? 0));
  const delivery = Math.max(0, Number(order.total_price) - subtotal - tax);
  const currentStep = statusIndex(order.status);
  const cancelledOrder = order.status === 'cancelled';

  return (
    <>
      <ClearCartOnMount enabled={Boolean(placed)} />
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page order-detail-page py-10 lg:py-14">
        <nav aria-label="Breadcrumb" className="text-sm text-muted">
          <Link href="/orders" className="hover:text-accent">
            Orders
          </Link>
          <span aria-hidden="true"> / </span>
          <span className="text-ink">#{order.id.slice(0, 8).toUpperCase()}</span>
        </nav>

        <div className="order-detail-page__heading mt-3 flex flex-wrap items-end justify-between gap-4">
          <div>
            <h1 className="font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
              {placed ? 'Thank you — order placed' : 'Order details'}
            </h1>
            <p className="mt-1 text-sm text-muted">
              Placed {formatDateTime(order.created_at)} ·{' '}
              <span className={`rounded-full px-2 py-0.5 text-[11px] font-semibold uppercase ${statusTone(order.status)}`}>
                {ORDER_STATUS_LABELS[order.status ?? 'pending'] ?? 'Placed'}
              </span>
            </p>
          </div>
          <Link
            href="/orders"
            className="text-sm font-medium text-muted hover:text-accent"
          >
            All orders
          </Link>
        </div>

        {placed && (
          <p
            role="status"
            className="mt-6 flex items-start gap-3 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success"
          >
            <CheckIcon className="mt-0.5 size-4 shrink-0" />
            Your order has been recorded. Arrange payment directly with the seller; MUDAY does not collect product payments at this time.
          </p>
        )}

        {cancelled && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-surface-variant px-4 py-3 text-sm text-ink">
            This order is marked as cancelled.
          </p>
        )}

        {error && (
          <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">
            {error}
          </p>
        )}

        <div className="mt-8 grid gap-8 lg:grid-cols-[1.5fr_1fr] lg:gap-12">
          <div className="space-y-6">
            {!cancelledOrder && (
              <section className="rounded-[var(--radius)] border border-line bg-surface p-6">
                <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                  Progress
                </h2>
                <ol className="mt-5 grid grid-cols-4 gap-2">
                  {STATUS_STEPS.map((step, index) => {
                    const done = index <= currentStep;
                    return (
                      <li key={step} className="flex flex-col items-center gap-2 text-center">
                        <span
                          className={`grid size-8 place-items-center rounded-full text-xs font-bold ${
                            done ? 'bg-accent text-on-accent' : 'bg-surface-variant text-muted'
                          }`}
                        >
                          {done ? <CheckIcon className="size-4" /> : index + 1}
                        </span>
                        <span
                          className={`text-[11px] leading-tight ${done ? 'font-medium text-ink' : 'text-muted'}`}
                        >
                          {STEP_LABELS[index]}
                        </span>
                      </li>
                    );
                  })}
                </ol>
                {order.tracking_number && (
                  <p className="mt-5 flex items-center gap-2 text-sm text-muted">
                    <TruckIcon className="size-4 text-accent" />
                    Tracking: <strong className="tnum text-ink">{order.tracking_number}</strong>
                  </p>
                )}
              </section>
            )}

            {!cancelledOrder && fulfillments && fulfillments.length > 0 && (
              <section className="order-packages rounded-[var(--radius)] border border-line bg-surface">
                <div className="border-b border-line-light px-6 py-4">
                  <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                    Shipment tracking
                  </h2>
                  <p className="mt-1 text-xs text-muted">
                    Pieces from different makers may arrive in separate packages.
                  </p>
                </div>
                <ul className="divide-y divide-line-light">
                  {fulfillments.map((fulfillment, index) => (
                    <li key={fulfillment.id} className="flex flex-wrap items-center justify-between gap-3 px-6 py-4">
                      <div>
                        <p className="text-sm font-semibold text-heading">Package {index + 1}</p>
                        <p className="mt-1 text-xs text-muted">
                          {fulfillment.shipping_carrier || 'Delivery partner'}
                          {fulfillment.tracking_number ? ` · ${fulfillment.tracking_number}` : ' · Tracking details pending'}
                        </p>
                      </div>
                      <span className={`rounded-full px-2.5 py-1 text-[11px] font-semibold uppercase ${statusTone(fulfillment.status)}`}>
                        {ORDER_STATUS_LABELS[fulfillment.status ?? 'pending'] ?? 'Processing'}
                      </span>
                    </li>
                  ))}
                </ul>
              </section>
            )}

            <section className="rounded-[var(--radius)] border border-line bg-surface">
              <h2 className="border-b border-line-light px-6 py-4 text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                {items.length} {items.length === 1 ? 'piece' : 'pieces'}
              </h2>
              <ul className="divide-y divide-line-light">
                {items.map((item) => (
                  <li key={item.id} className="flex gap-4 px-6 py-4">
                    <div className="relative size-20 shrink-0 overflow-hidden rounded-[var(--radius-sm)] bg-surface-variant">
                      {item.image ? (
                        <Image src={item.image} alt={item.name} fill sizes="80px" className="object-cover" />
                      ) : null}
                    </div>
                    <div className="min-w-0 flex-1">
                      {item.product ? (
                        <Link href={item.product} className="text-sm font-medium text-ink hover:text-accent">
                          {item.name}
                        </Link>
                      ) : (
                        <p className="text-sm font-medium text-ink">{item.name}</p>
                      )}
                      <p className="tnum mt-1 text-xs text-muted">
                        Qty {item.qty} · {money(item.price, order.currency ?? 'ETB')} each
                      </p>
                    </div>
                    <p className="tnum shrink-0 text-sm font-semibold text-heading">
                      {money(item.price * item.qty, order.currency ?? 'ETB')}
                    </p>
                  </li>
                ))}
              </ul>
            </section>
          </div>

          <aside className="space-y-4">
            <section className="rounded-[var(--radius)] border border-line bg-surface p-6">
              <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                Summary
              </h2>
              <dl className="mt-4 space-y-3 text-sm">
                <div className="flex justify-between">
                  <dt className="text-muted">Subtotal</dt>
                  <dd className="tnum font-medium text-ink">{money(subtotal, order.currency ?? 'ETB')}</dd>
                </div>
                <div className="flex justify-between">
                  <dt className="text-muted">Tax</dt>
                  <dd className="tnum font-medium text-ink">{money(tax, order.currency ?? 'ETB')}</dd>
                </div>
                <div className="flex justify-between">
                  <dt className="text-muted">Delivery / other charges</dt>
                  <dd className="tnum font-medium text-ink">
                    {delivery > 0 ? money(delivery, order.currency ?? 'ETB') : 'Not itemized'}
                  </dd>
                </div>
                <div className="flex justify-between border-t border-line-light pt-3">
                  <dt className="font-semibold text-heading">Total</dt>
                  <dd className="tnum font-semibold text-heading">
                    {money(Number(order.total_price), order.currency ?? 'ETB')}
                  </dd>
                </div>
                <div className="flex justify-between text-xs text-muted">
                  <dt>Payment</dt>
                  <dd>
                    {order.payment_method === 'direct'
                      ? 'Arrange with seller'
                      : order.payment_method === 'cod'
                        ? 'Cash on delivery'
                        : order.payment_method === 'bank_transfer'
                          ? 'Bank transfer'
                          : order.payment_method === 'card'
                            ? 'Card'
                            : 'Not specified'}
                    {order.is_paid ? ' · paid' : order.payment_method === 'direct' ? ' · arranged outside MUDAY' : ' · unpaid'}
                  </dd>
                </div>
              </dl>
            </section>

            <section className="rounded-[var(--radius)] border border-line bg-surface p-6">
              <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                Delivering to
              </h2>
              {shippingAddress ? (
                <>
                  {!order.shipping_address && (
                    <p className="mb-3 rounded-[var(--radius-sm)] bg-warning-soft px-3 py-2 text-xs leading-relaxed text-warning">
                      This older order does not contain a checkout-time address snapshot. The address shown is your current saved default address.
                    </p>
                  )}
                  <address className="mt-3 space-y-0.5 text-sm not-italic text-ink">
                  <p className="font-medium">{shippingAddress.full_name}</p>
                  <p className="text-muted">{shippingAddress.address_line1}</p>
                  {shippingAddress.address_line2 && <p className="text-muted">{shippingAddress.address_line2}</p>}
                  {shippingAddress.postal_code && shippingAddress.postal_code !== '0000' && <p className="text-muted">Postal code: {shippingAddress.postal_code}</p>}
                  {shippingAddress.delivery_notes && (
                    <p className="text-muted">Delivery note: {shippingAddress.delivery_notes}</p>
                  )}
                  <p className="text-muted">{shippingAddress.city}{shippingAddress.state ? `, ${shippingAddress.state}` : ''}, {shippingAddress.country || 'Ethiopia'}</p>
                  <p className="tnum mt-1 text-muted">{shippingAddress.phone_number}</p>
                  </address>
                </>
              ) : (
                <p className="mt-3 text-sm text-muted">
                  Delivery details are with the seller.
                </p>
              )}
            </section>

            <div className="rounded-[var(--radius)] border border-line bg-surface p-6 text-sm">
              <p className="flex items-center gap-2 text-ink">
                <TruckIcon className="size-4 text-accent" /> Order assistance
              </p>
              <p className="mt-2 text-xs leading-relaxed text-muted">
                Need help understanding this order or its current status? Contact the MUDAY team.
              </p>
              <Link
                href={`/help?order=${order.id}`}
                className="mt-3 inline-flex h-10 items-center rounded-full border border-line px-4 text-xs font-semibold text-ink hover:border-ink"
              >
                Get help with this order
              </Link>
            </div>

            {order.status === 'pending' && (
              <form action={cancelOrder}>
                <input type="hidden" name="orderId" value={order.id} />
                <button
                  type="submit"
                  className="h-11 w-full rounded-full border border-line text-sm font-semibold text-danger transition-colors hover:border-danger/40 hover:bg-danger-soft"
                >
                  Cancel this order
                </button>
              </form>
            )}
          </aside>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
