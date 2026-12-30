import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { money } from '@/lib/catalogue';
import { confirmDirectSettlement, restockOrderReturn, reviewOrderReturn, updateSellerFulfillment } from './actions';

export const metadata: Metadata = {
  title: 'Manage seller orders',
  robots: { index: false, follow: false },
};

type FulfillmentItem = { id?: string; product_id?: string; name?: string; qty?: number; quantity?: number; price?: number };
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
  fulfillment_notes: string | null;
  items: FulfillmentItem[] | null;
};
type DirectSettlement = { fulfillment_id: string; amount: number | string; currency: string; method: string; confirmed_at: string };
type ReturnCase = { id: string; fulfillment_id: string; status: string; reason: string; items: FulfillmentItem[]; seller_response: string | null; requested_at: string };

const filters = ['all', 'pending', 'processing', 'delivered', 'cancelled'];
const statusLabel = (status: string) => ({
  pending: 'Awaiting seller action',
  processing: 'In progress',
  shipped: 'Legacy shipment record',
  delivered: 'Completed',
  cancelled: 'Cancelled',
}[status] ?? status);

const statusClass = (status: string) => ({
  pending: 'bg-warning-soft text-warning',
  processing: 'bg-accent-soft text-accent',
  delivered: 'bg-success-soft text-success',
  cancelled: 'bg-danger-soft text-danger',
}[status] ?? 'bg-surface-variant text-muted');

export default async function SellerOrdersPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string; error?: string; updated?: string; settlement?: string; return?: string }>;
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
    .select('fulfillment_id, order_id, fulfillment_status, subtotal, currency, created_at, payment_method, is_paid, buyer_name, buyer_display_name, fulfillment_notes, items')
    .order('created_at', { ascending: false })
    .limit(100);
  if (activeFilter !== 'all') query = query.eq('fulfillment_status', activeFilter);
  const { data, error } = await query;
  const orders = (data ?? []) as Fulfillment[];
  const fulfillmentIds = orders.map((order) => order.fulfillment_id);
  const [{ data: settlementRows }, { data: returnRows }] = fulfillmentIds.length
    ? await Promise.all([
        supabase.from('direct_settlement_confirmations')
          .select('fulfillment_id, amount, currency, method, confirmed_at')
          .in('fulfillment_id', fulfillmentIds),
        supabase.from('order_returns')
          .select('id, fulfillment_id, status, reason, items, seller_response, requested_at')
          .in('fulfillment_id', fulfillmentIds)
          .order('requested_at', { ascending: false }),
      ])
    : [{ data: [] }, { data: [] }];
  const settlements = (settlementRows ?? []) as DirectSettlement[];
  const returnCases = (returnRows ?? []) as ReturnCase[];

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">Order fulfillment</h1>
            <p className="mt-2 text-sm text-muted">Manage orders and confirm completion after you and the buyer have independently arranged the exchange.</p>
          </div>
          <Link href="/seller/dashboard" className="text-sm font-semibold text-accent hover:underline">Back to dashboard</Link>
        </div>

        {(params.updated || params.settlement || params.return) && <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">{params.settlement ? 'Direct settlement recorded.' : params.return === 'restocked' ? 'Returned items received and added back to inventory.' : params.return ? 'Return request updated.' : 'Fulfillment status updated successfully.'}</p>}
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
              const canComplete = order.fulfillment_status === 'processing' || order.fulfillment_status === 'shipped';
              const customerName = order.buyer_display_name || order.buyer_name || 'Customer';
              const settlement = settlements.find((entry) => entry.fulfillment_id === order.fulfillment_id);
              const packageReturns = returnCases.filter((entry) => entry.fulfillment_id === order.fulfillment_id);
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

                  <p className="mt-3 rounded-[var(--radius-sm)] bg-surface-variant/40 px-4 py-3 text-xs leading-5 text-muted">Contact the buyer to arrange the exchange directly. Muday does not provide delivery or courier services.</p>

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
                  {order.fulfillment_notes && <p className="mt-2 text-xs leading-5 text-muted">Note: {order.fulfillment_notes}</p>}

                  {order.payment_method === 'direct' && (
                    <section className="mt-4 rounded-[var(--radius-sm)] border border-line-light bg-surface-variant/40 p-4">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <p className="text-xs font-semibold uppercase tracking-[0.1em] text-muted">Direct seller settlement</p>
                        {settlement ? (
                          <span className="rounded-full bg-success-soft px-3 py-1 text-[11px] font-semibold text-success">Confirmed · {settlement.method.replaceAll('_', ' ')}</span>
                        ) : (
                          <span className="rounded-full bg-warning-soft px-3 py-1 text-[11px] font-semibold text-warning">Not yet confirmed</span>
                        )}
                      </div>
                      {settlement ? (
                        <p className="mt-2 text-xs text-muted">
                          Received {money(Number(settlement.amount), settlement.currency)} · {new Date(settlement.confirmed_at).toLocaleString('en-ET', { dateStyle: 'medium', timeStyle: 'short' })}
                        </p>
                      ) : (
                        <form action={confirmDirectSettlement} className="mt-3 grid gap-2 sm:grid-cols-2">
                          <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                          <label className="text-xs font-semibold text-muted">Payment received through
                            <select name="method" required defaultValue="cash" className="mt-1 h-10 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink">
                              <option value="cash">Cash</option>
                              <option value="bank_transfer">Bank transfer</option>
                              <option value="telebirr">Telebirr</option>
                              <option value="mobile_money">Other mobile money</option>
                              <option value="other">Other</option>
                            </select>
                          </label>
                          <label className="text-xs font-semibold text-muted">Reference (optional)
                            <input name="reference" maxLength={200} placeholder="Transaction or receipt reference" className="mt-1 h-10 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink" />
                          </label>
                          <label className="text-xs font-semibold text-muted sm:col-span-2">Note (optional)
                            <input name="notes" maxLength={1000} placeholder="Settlement note" className="mt-1 h-10 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink" />
                          </label>
                          <p className="text-xs leading-5 text-muted sm:col-span-2">This records the seller's confirmation of the package subtotal. It does not mark a platform payment as paid.</p>
                          <button type="submit" className="h-10 rounded-full bg-accent px-5 text-xs font-semibold text-on-accent sm:col-span-2">Confirm payment received</button>
                        </form>
                      )}
                    </section>
                  )}

                  {packageReturns.length > 0 && (
                    <section className="mt-4 rounded-[var(--radius-sm)] border border-line-light p-4">
                      <p className="text-xs font-semibold uppercase tracking-[0.1em] text-muted">Return requests</p>
                      <div className="mt-3 space-y-3">
                        {packageReturns.map((returnCase) => (
                          <div key={returnCase.id} className="rounded-lg bg-surface-variant/50 p-3">
                            <div className="flex flex-wrap items-center justify-between gap-2">
                              <span className="text-xs font-semibold text-heading">Return · {returnCase.status}</span>
                              <span className="text-[11px] text-muted">{new Date(returnCase.requested_at).toLocaleDateString('en-ET')}</span>
                            </div>
                            <p className="mt-2 text-xs text-ink">{returnCase.reason}</p>
                            <p className="mt-1 text-xs text-muted">{returnCase.items.map((item) => `${item.name || item.product_id || item.id} × ${item.quantity ?? item.qty}`).join(', ')}</p>
                            {returnCase.seller_response && <p className="mt-1 text-xs text-muted">Response: {returnCase.seller_response}</p>}
                            {returnCase.status === 'requested' && (
                              <div className="mt-3 flex flex-wrap gap-2">
                                {(['approved', 'rejected'] as const).map((decision) => (
                                  <form action={reviewOrderReturn} key={decision} className="flex flex-1 gap-2">
                                    <input type="hidden" name="returnId" value={returnCase.id} />
                                    <input type="hidden" name="decision" value={decision} />
                                    <button type="submit" className={decision === 'approved' ? 'h-9 flex-1 rounded-full bg-accent px-3 text-xs font-semibold text-on-accent' : 'h-9 flex-1 rounded-full border border-danger/40 px-3 text-xs font-semibold text-danger'}>{decision === 'approved' ? 'Approve return' : 'Reject return'}</button>
                                  </form>
                                ))}
                              </div>
                            )}
                            {returnCase.status === 'approved' && (
                              <form action={restockOrderReturn} className="mt-3">
                                <input type="hidden" name="returnId" value={returnCase.id} />
                                <button type="submit" className="h-9 w-full rounded-full bg-success-soft px-3 text-xs font-semibold text-success">Confirm received &amp; restock items</button>
                              </form>
                            )}
                          </div>
                        ))}
                      </div>
                    </section>
                  )}

                  {canProcess && (
                    <form action={updateSellerFulfillment} className="mt-5 rounded-[var(--radius-sm)] bg-surface-variant/60 p-4">
                      <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                      <input type="hidden" name="status" value="processing" />
                      <p className="text-xs leading-5 text-muted">Confirm payment arrangements directly with the buyer, then accept the order to begin processing.</p>
                      <button type="submit" className="mt-3 h-11 w-full rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Accept order &amp; start processing</button>
                    </form>
                  )}
                  {canComplete && (
                    <>
                      <form action={updateSellerFulfillment} className="mt-5 rounded-[var(--radius-sm)] bg-surface-variant/60 p-4">
                        <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                        <input type="hidden" name="status" value="delivered" />
                        <p className="text-xs leading-5 text-muted">Use this only after the buyer and seller have independently completed their exchange. Muday does not arrange or verify the physical exchange.</p>
                        <button type="submit" className="mt-3 h-11 w-full rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Mark order completed</button>
                      </form>
                      <form action={updateSellerFulfillment} className="mt-3 flex flex-wrap items-end gap-3 rounded-[var(--radius-sm)] border border-danger/20 bg-danger-soft/30 p-4">
                        <input type="hidden" name="fulfillmentId" value={order.fulfillment_id} />
                        <input type="hidden" name="status" value="cancelled" />
                        <label className="min-w-0 flex-1 text-xs font-semibold text-muted">Cancellation note (optional)
                          <input name="notes" placeholder="Reason for cancelling this order" className="mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent" />
                        </label>
                        <button type="submit" className="h-11 rounded-full border border-danger/40 px-5 text-sm font-semibold text-danger transition-colors hover:bg-danger-soft">Cancel order</button>
                      </form>
                    </>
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
