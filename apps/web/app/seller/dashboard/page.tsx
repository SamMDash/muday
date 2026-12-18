import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { money } from '@/lib/catalogue';

export const metadata: Metadata = {
  title: 'Seller dashboard',
  robots: { index: false, follow: false },
};

type Fulfillment = {
  fulfillment_id: string;
  order_id: string;
  fulfillment_status: string;
  subtotal: number | string;
  currency: string | null;
  created_at: string;
  is_paid: boolean | null;
  payment_method: string | null;
  tracking_number: string | null;
  items: unknown;
};

const statusLabel = (status: string) => ({
  pending: 'Awaiting payment',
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

export default async function SellerDashboardPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/seller/dashboard');

  const [{ data: profile }, { data: shop, error: shopError }, { data: products, error: productsError }, { count: productCount, error: productCountError }, { data: fulfillments, error: fulfillmentError }, { data: sellerMetrics, error: sellerMetricsError }] = await Promise.all([
    supabase.from('profiles').select('name, role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('shop_name, approval_status, is_verified, rating, total_sales').eq('id', user.id).maybeSingle(),
    supabase.from('products').select('id, name, price, currency, status, count_in_stock, thumbnail_url, created_at').eq('seller_id', user.id).order('created_at', { ascending: false }).limit(8),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id),
    supabase.from('seller_order_fulfillments_view').select('fulfillment_id, order_id, fulfillment_status, subtotal, currency, created_at, is_paid, payment_method, tracking_number, items').order('created_at', { ascending: false }).limit(8),
    supabase.rpc('get_seller_fulfillment_summary'),
  ]);

  if (profile?.role !== 'seller' || !shop) redirect('/seller');
  const approval = shop.approval_status ?? 'pending';
  const verified = shop.is_verified === true || approval === 'approved';
  const orderRows = (fulfillments ?? []) as Fulfillment[];
  const metrics = (sellerMetrics ?? {}) as Record<string, unknown>;
  const totalOrders = Number(metrics.total_orders ?? 0);
  const activeOrders = Number(metrics.active_orders ?? 0);
  const revenueByCurrency = metrics.revenue_by_currency && typeof metrics.revenue_by_currency === 'object'
    ? Object.entries(metrics.revenue_by_currency as Record<string, number>)
        .filter(([, amount]) => Number.isFinite(Number(amount)) && Number(amount) > 0)
        .sort((a, b) => a[0] === 'ETB' ? -1 : b[0] === 'ETB' ? 1 : a[0].localeCompare(b[0]))
    : [];
  const revenueLabel = revenueByCurrency.length
    ? `${money(Number(revenueByCurrency[0][1]), revenueByCurrency[0][0])}${revenueByCurrency.length > 1 ? ` +${revenueByCurrency.length - 1} more` : ''}`
    : '—';
  const hasQueryError = Boolean(shopError || productsError || productCountError || fulfillmentError || sellerMetricsError);

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-5">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[40px]">Seller dashboard</h1>
            <p className="mt-2 text-sm text-muted">Welcome back, {profile.name || shop.shop_name}.</p>
          </div>
          <div className="flex flex-wrap gap-3">
            <Link href="/seller/dashboard/analytics" className="text-sm font-semibold text-accent hover:underline">Sales & reports</Link>
            <Link href="/seller" className="text-sm font-semibold text-accent hover:underline">Seller resources</Link>
          </div>
        </div>

        {hasQueryError && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] border border-warning/20 bg-warning-soft px-4 py-3 text-sm text-warning">
            Some dashboard information could not be loaded. Refresh the page or contact seller support if the issue continues.
          </p>
        )}

        <section className="mt-8 rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-6">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="text-xs font-semibold uppercase tracking-[0.14em] text-muted">Your storefront</p>
              <h2 className="mt-1 font-display text-2xl text-heading">{shop.shop_name}</h2>
            </div>
            <div className="flex flex-wrap items-center gap-3">
              <Link href="/seller/dashboard/profile" className="rounded-full border border-line px-4 py-2 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent">Edit shop profile</Link>
              <span className={`rounded-full px-3 py-1.5 text-xs font-semibold ${verified ? 'bg-success-soft text-success' : approval === 'rejected' ? 'bg-danger-soft text-danger' : 'bg-warning-soft text-warning'}`}>
                {verified ? 'Verified seller' : approval === 'rejected' ? 'Application needs attention' : 'Pending review'}
              </span>
            </div>
          </div>
          <p className="mt-3 max-w-2xl text-sm leading-6 text-muted">
            {verified
              ? 'Your shop is approved. Keep product information, stock levels and order fulfillment up to date.'
              : approval === 'rejected'
                ? 'Your application was not approved. Contact seller support for clarification and next steps.'
                : 'Your application is under review. You can prepare your shop profile; product submissions open after approval.'}
          </p>
          {approval === 'rejected' && <a href="mailto:sellers@muday.et" className="mt-4 inline-flex text-sm font-semibold text-accent hover:underline">Contact seller support</a>}
        </section>

        <section className="mt-6 grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          {[
            ['Products listed', String(productCount ?? products?.length ?? 0), 'Latest 8 shown below'],
            ['Orders', String(totalOrders), 'All seller orders'],
            ['Active fulfillment', String(activeOrders), 'Processing or shipped'],
            ['Settled sales', revenueLabel, 'Confirmed settlements and paid orders'],
          ].map(([label, value, hint]) => (
            <div key={label} className="rounded-[var(--radius)] border border-line bg-surface p-5">
              <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">{label}</p>
              <p className="tnum mt-3 font-display text-2xl text-heading">{value}</p>
              <p className="mt-1 text-xs text-muted-2">{hint}</p>
            </div>
          ))}
        </section>

        <div className="mt-8 grid gap-6 xl:grid-cols-[1.1fr_0.9fr]">
          <section className="overflow-hidden rounded-[var(--radius)] border border-line bg-surface">
            <div className="flex items-center justify-between border-b border-line-light px-5 py-4">
              <div>
                <h2 className="font-semibold text-heading">Your products</h2>
                <p className="mt-0.5 text-xs text-muted">Most recently updated listings</p>
              </div>
              <div className="flex gap-3">
                {verified && <Link href="/seller/dashboard/products/create" className="text-xs font-semibold text-accent hover:underline">Add product</Link>}
                <Link href="/seller/dashboard/products" className="text-xs font-semibold text-accent hover:underline">Manage products</Link>
              </div>
            </div>
            {!products?.length ? (
              <div className="px-5 py-10 text-center">
                <p className="text-sm text-muted">No products are listed yet.</p>
                <p className="mt-1 text-xs text-muted-2">{verified ? 'Create your first listing from the web portal or MUDAY app.' : 'Product submissions unlock after your seller application is approved.'}</p>
              </div>
            ) : (
              <ul className="divide-y divide-line-light">
                {products.map((product) => (
                  <li key={product.id} className="flex items-center justify-between gap-4 px-5 py-4">
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium text-ink">{product.name}</p>
                      <p className="mt-1 text-xs text-muted">{Number(product.count_in_stock ?? 0)} in stock · {money(Number(product.price), product.currency ?? 'ETB')}</p>
                    </div>
                    <span className={`shrink-0 rounded-full px-2.5 py-1 text-[10px] font-semibold uppercase ${product.status === 'approved' ? 'bg-success-soft text-success' : product.status === 'rejected' ? 'bg-danger-soft text-danger' : 'bg-warning-soft text-warning'}`}>
                      {product.status ?? 'pending'}
                    </span>
                  </li>
                ))}
              </ul>
            )}
          </section>

          <section className="overflow-hidden rounded-[var(--radius)] border border-line bg-surface">
            <div className="flex items-center justify-between border-b border-line-light px-5 py-4">
              <div>
                <h2 className="font-semibold text-heading">Recent orders</h2>
                <p className="mt-0.5 text-xs text-muted">Your seller fulfillment packages</p>
              </div>
              <Link href="/seller/dashboard/orders" className="text-xs font-semibold text-accent hover:underline">Manage orders</Link>
            </div>
            {!orderRows.length ? (
              <div className="px-5 py-10 text-center">
                <p className="text-sm text-muted">No customer orders yet.</p>
                <p className="mt-1 text-xs text-muted-2">New orders containing your products will appear here.</p>
              </div>
            ) : (
              <ul className="divide-y divide-line-light">
                {orderRows.map((order) => (
                  <li key={order.fulfillment_id} className="flex items-center justify-between gap-4 px-5 py-4">
                    <div className="min-w-0">
                      <p className="text-sm font-medium text-ink">Order #{order.order_id.slice(0, 8).toUpperCase()}</p>
                      <p className="mt-1 text-xs text-muted">{money(Number(order.subtotal), order.currency ?? 'ETB')}</p>
                      {order.tracking_number && <p className="mt-1 truncate text-xs text-muted-2">Tracking: {order.tracking_number}</p>}
                    </div>
                    <span className={`shrink-0 rounded-full px-2.5 py-1 text-[10px] font-semibold ${statusClass(order.fulfillment_status)}`}>
                      {statusLabel(order.fulfillment_status)}
                    </span>
                  </li>
                ))}
              </ul>
            )}
          </section>
        </div>

        <p className="mt-6 text-xs leading-5 text-muted-2">
          This dashboard is an overview. Once your seller application is approved, you can create and manage product listings, review orders and manage fulfillment from the web portal or MUDAY app.
        </p>
      </main>
      <SiteFooter />
    </>
  );
}
