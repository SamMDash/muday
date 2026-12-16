import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { money } from '@/lib/catalogue';
import { updateSellerFulfillment } from './actions';

export const metadata: Metadata = {
  title: 'Manage seller orders',
  robots: { index: false, follow: false },
};

type FulfillmentItem = { name?: string; qty?: number; price?: number };
type ShippingAddress = {
  full_name?: string | null;
  phone_number?: string | null;
  address_line1?: string | null;
  address_line2?: string | null;
  city?: string | null;
  state?: string | null;
  postal_code?: string | null;
  country?: string | null;
};
type Fulfillment = {
  fulfillment_id: string;
  order_id: string;
  fulfillment_status: string;
  subtotal: number | string;
  currency: string | null;
  created_at: string;
  payment_method: string | null;
  is_paid: boolean | null;
  buyer_name: string | null;
  buyer_display_name: string | null;
  shipping_address: ShippingAddress | null;
  tracking_number: string | null;
  shipping_carrier: string | null;
  fulfillment_notes: string | null;
  items: FulfillmentItem[] | null;
};

const filters = ['all', 'pending', 'processing', 'shipped', 'delivered', 'cancelled'];
const statusLabel = (status: string) => ({
  pending: 'Awaiting seller action',
  processing: 'Ready to fulfill',
  shipped: 'Shipped',
  delivered: 'Delivered',
  cancelled: 'Cancelled',
}[status] ?? status);

const statusClass = (status: string) => ({
  pending: 'bg-warning-soft text-warning',
  processing: 'bg-accent-soft text-accent',
  shipped: 'bg-info-soft text-info',
  delivered: 'bg-success-soft text-success',
  cancelled: 'bg-danger-soft text-danger',
}[status] ?? 'bg-surface-variant text-muted');

export default async function SellerOrdersPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string; error?: string; updated?: string }>;
}) {
  const params = await searchParams;
  const activeFilter = filters.includes(params.status ?? 'all') ? params.status ?? 'all' : 'all';
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Forders');

  const [{ data: profile }, { data: shop }] = await Promise.all([
    supabase.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('id').eq('id', user.id).maybeSingle(),
  ]);
  if (profile?.role !== 'seller' || !shop) redirect('/seller');

  let query = supabase
    .from('seller_order_fulfillments_view')
    .select('fulfillment_id, order_id, fulfillment_status, subtotal, currency, created_at, payment_method, is_paid, buyer_name, buyer_display_name, shipping_address, tracking_number, shipping_carrier, fulfillment_notes, items')
    .order('created_at', { ascending: false })
    .limit(100);
  if (activeFilter !== 'all') query = query.eq('fulfillment_status', activeFilter);
  const { data, error } = await query;
  const orders = (data ?? []) as Fulfillment[];

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">Order fulfillment</h1>
            <p className="mt-2 text-sm text-muted">Review packages, add tracking details and update delivery progress.</p>
          </div>
          <Link href="/seller/dashboard" className="text-sm font-semibold text-accent hover:underline">Back to dashboard</Link>
        </div>

        {params.updated && <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">Fulfillment status updated successfully.</p>}
        {params.error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}
        {error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">Orders could not be loaded. Refresh the page or contact seller support.</p>}

        <nav aria-label="Filter orders" className="mt-7 flex gap-2 overflow-x-auto pb-2">
          {filters.map((filter) => (
            <Link
              key={filter}
              href={filter === 'all' ? '/seller/dashboard/orders' : `/seller/dashboard/orders?status=${filter}`}
              aria-current={activeFilter === filter ? 'page' : undefined}
              className={`shrink-0 rounded-full border px-4 py-2 text-xs font-semibold capitalize transition-colors ${activeFilter === filter ? 'border-accent bg-accent text-on-accent' : 'border-line bg-surface text-muted hover:border-accent/50 hover:text-heading'}`}
            >
              {filter === 'pending' ? 'Awaiting payment' : filter}
            </Link>
          ))}
        </nav>

        {!orders.length ? (
          <section className="mt-5 rounded-[var(--radius)] border border-line bg-surface px-6 py-14 text-center">
            <h2 className="font-display text-2xl text-heading">No {activeFilter === 'all' ? '' : statusLabel(activeFilter).toLowerCase() + ' '}orders</h2>
            <p className="mx-auto mt-2 max-w-md text-sm leading-6 text-muted">Packages containing your products will appear here when customers place orders.</p>
          </section>
        ) : (
          <div className="mt-5 space-y-4">
            {orders.map((order) => {
              const items = Array.isArray(order.items) ? order.items : [];
              const canProcess = order.fulfillment_status === 'pending' && (order.payment_method === 'direct' || order.is_paid === true);
              const canShip = order.fulfillment_status === 'processing';
              const canDeliver = order.fulfillment_status === 'shipped';
              const shippingAddress = order.shipping_address ?? {};
              const customerName = shippingAddress.full_name || order.buyer_display_name || order.buyer_name || 'Customer';
              return (
                <article key={order.fulfillment_id} className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-6">
                  <div className="flex flex-wrap items-start justify-between gap-3">
                    <div>
                      <p className="text-sm font-semibold text-heading">Order #{order.order_id.slice(0, 8).toUpperCase()}</p>
                      <p className="mt-1 text-xs text-muted">{customerName}</p>
                      <p className="mt-1 text-xs text-muted">{new Date(order.created_at).toLocaleString('en-ET', { dateStyle: 'medium', timeStyle: 'short' })}</p>
                    </div>
                    <span className={`rounded-full px-3 py-1.5 text-[11px] font-semibold ${statusClass(order.fulfillment_status)}`}>{statusLabel(order.fulfillment_status)}</span>
                  </div>

                  <section className="mt-4 rounded-[var(--radius-sm)] border border-line-light bg-surface-variant/40 p-4">
                    <p className="text-[11px] font-semibold uppercase tracking-[0.12em] text-muted">Delivery address</p>
                    {order.shipping_address ? (
                      <>
                        <p className="mt-2 text-sm font-semibold text-heading">{customerName}</p>
                        <p className="mt-1 text-sm leading-6 text-ink">
                          {[shippingAddress.address_line1, shippingAddress.address_line2].filter(Boolean).join(', ')}
                          <br />
                          {[shippingAddress.city, shippingAddress.state, shippingAddress.postal_code].filter(Boolean).join(', ')}
                          <br />
                          {shippingAddress.country || 'Ethiopia'}
                        </p>
                        {shippingAddress.phone_number && <p className="mt-2 text-sm font-semibold text-accent">Phone: {shippingAddress.phone_number}</p>}
                      </>
                    ) : (
                      <p className="mt-2 text-sm text-warning">No delivery address is available. Contact support before dispatch.</p>
                    )}
                  </section>

                  <div className="mt-4 divide-y divide-line-light border-y border-line-light">
                    {items.map((item, index) => (
                      <div key={index} className="flex items-center justify-between gap-4 py-3 text-sm">
                        <div className="min-w-0">
                          <p className="truncate font-medium text-ink">{item.name || 'Product'}</p>
                          <p className="mt-0.5 text-xs text-muted">Quantity: {Number(item.qty ?? 1)}</p>
                        </div>
                        <p className="tnum shrink-0 text-sm text-muted">{money(Number(item.price ?? 0) * Number(item.qty ?? 1), order.currency ?? 'ETB')}</p>
                      </div>
                    ))}
                  </div>

                  <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
                    <p className="text-xs text-muted">Package subtotal</p>
                    <p className="tnum font-semibold text-heading">{money(Number(order.subtotal), order.currency ?? 'ETB')}</p>
                  </div>
                  {order.tracking_number && (
                    <p className="mt-2 text-xs text-muted">Tracking: <span className="font-semibold text-ink">{order.shipping_carrier || 'Courier'} · {order.tracking_number}</span></p>
                  )}
                  {order.fulfillment_notes && <p className="mt-2 text-xs leading-5 text-muted">Note: {order.fulfillment_notes}</p>}

                  {canProcess && (
                    <form action={updateSellerFulfillment} className="mt-5 rounded-[var(--radius-sm)] bg-surface-variant/60 p-4">
                      <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                      <input type="hidden" name="status" value="processing" />
                      <p className="text-xs leading-5 text-muted">Direct-settlement order. Confirm payment arrangements with the buyer, then accept the package to reserve the fulfillment workflow.</p>
                      <button type="submit" className="mt-3 h-11 w-full rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Accept order &amp; start processing</button>
                    </form>
                  )}
                  {canShip && (
                    <form action={updateSellerFulfillment} className="mt-5 grid gap-3 rounded-[var(--radius-sm)] bg-surface-variant/60 p-4 sm:grid-cols-2">
                      <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                      <input type="hidden" name="status" value="shipped" />
                      <label className="text-xs font-semibold text-muted">Carrier
                        <input name="shippingCarrier" required defaultValue="Ethiopian Postal Service" className="mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent" />
                      </label>
                      <label className="text-xs font-semibold text-muted">Tracking number
                        <input name="trackingNumber" required placeholder="Enter tracking number" className="mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent" />
                      </label>
                      <label className="text-xs font-semibold text-muted sm:col-span-2">Fulfillment note (optional)
                        <input name="notes" placeholder="Add a dispatch note" className="mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent" />
                      </label>
                      <button type="submit" className="h-11 rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover sm:col-span-2">Mark as shipped</button>
                    </form>
                  )}
                  {canShip && (
                    <form action={updateSellerFulfillment} className="mt-3 flex flex-wrap items-end gap-3 rounded-[var(--radius-sm)] border border-danger/20 bg-danger-soft/30 p-4">
                      <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                      <input type="hidden" name="status" value="cancelled" />
                      <label className="min-w-0 flex-1 text-xs font-semibold text-muted">Cancellation note (optional)
                        <input name="notes" placeholder="Reason for cancelling this package" className="mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent" />
                      </label>
                      <button type="submit" className="h-11 rounded-full border border-danger/40 px-5 text-sm font-semibold text-danger transition-colors hover:bg-danger-soft">Cancel package</button>
                    </form>
                  )}
                  {canDeliver && (
                    <form action={updateSellerFulfillment} className="mt-5 flex flex-wrap items-end gap-3 rounded-[var(--radius-sm)] bg-surface-variant/60 p-4">
                      <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                      <input type="hidden" name="status" value="delivered" />
                      <label className="min-w-0 flex-1 text-xs font-semibold text-muted">Delivery note (optional)
                        <input name="notes" placeholder="Confirm delivery details" className="mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent" />
                      </label>
                      <button type="submit" className="h-11 rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Mark as delivered</button>
                    </form>
                  )}
                  {order.fulfillment_status === 'pending' && (
                    <p className="mt-4 rounded-lg bg-warning-soft px-4 py-3 text-xs leading-5 text-warning">
                      {order.payment_method === 'direct'
                        ? 'Direct seller settlement: confirm the arrangement with the buyer, then accept the package to begin processing.'
                        : order.is_paid
                          ? 'Payment is recorded, but the fulfillment package is not yet ready for dispatch.'
                          : 'Payment confirmation is required before fulfillment can begin.'}
                    </p>
                  )}
                </article>
              );
            })}
          </div>
        )}
      </main>
      <SiteFooter />
    </>
  );
}
