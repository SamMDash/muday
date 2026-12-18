import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { createClient } from '@/lib/supabase/server';
import { money } from '@/lib/catalogue';

export const metadata: Metadata = {
  title: 'Seller analytics and reports',
  robots: { index: false, follow: false },
};

type Fulfillment = {
  fulfillment_id: string;
  order_id: string;
  fulfillment_status: string;
  subtotal: number | string;
  currency: string | null;
  created_at: string;
  tracking_number: string | null;
};

function amount(value: unknown) {
  const number = Number(value ?? 0);
  return Number.isFinite(number) ? number : 0;
}

export default async function SellerAnalyticsPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fanalytics');

  const [{ data: profile }, { data: shop }, metricsResult, recentResult, totalProducts, approvedProducts, pendingProducts, lowStock, outOfStock] = await Promise.all([
    supabase.from('profiles').select('name, role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('shop_name, approval_status, is_verified').eq('id', user.id).maybeSingle(),
    supabase.rpc('get_seller_fulfillment_summary'),
    supabase.from('seller_order_fulfillments_view')
      .select('fulfillment_id, order_id, fulfillment_status, subtotal, currency, created_at, tracking_number')
      .order('created_at', { ascending: false })
      .limit(8),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id).eq('status', 'approved'),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id).eq('status', 'pending'),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id).gt('count_in_stock', 0).lte('count_in_stock', 5),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id).eq('count_in_stock', 0),
  ]);

  if (profile?.role !== 'seller' || !shop) redirect('/seller');
  const metrics = (metricsResult.data ?? {}) as Record<string, unknown>;
  const revenueByCurrency = metrics.revenue_by_currency && typeof metrics.revenue_by_currency === 'object'
    ? Object.entries(metrics.revenue_by_currency as Record<string, number>)
        .filter(([, value]) => amount(value) > 0)
        .sort((a, b) => a[0] === 'ETB' ? -1 : b[0] === 'ETB' ? 1 : a[0].localeCompare(b[0]))
    : [];
  const fulfillments = (recentResult.data ?? []) as Fulfillment[];
  const hasError = Boolean(metricsResult.error || recentResult.error || totalProducts.error || approvedProducts.error || pendingProducts.error || lowStock.error || outOfStock.error);
  const statuses = [
    ['Processing', amount(metrics.processing)],
    ['Shipped', amount(metrics.shipped)],
    ['Delivered', amount(metrics.delivered)],
    ['Cancelled', amount(metrics.cancelled)],
  ] as const;

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-[1240px] py-8 sm:py-10">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · SELLER REPORTS</p>
            <h1 className="mt-2 font-display text-3xl font-semibold tracking-tight text-heading sm:text-[38px]">Sales & operations</h1>
            <p className="mt-2 text-sm text-muted">Account-wide fulfillment, confirmed sales and catalogue health.</p>
          </div>
          <Link href="/seller/dashboard" className="text-sm font-semibold text-accent hover:underline">Back to dashboard</Link>
        </div>

        {hasError && <p role="alert" className="mt-6 rounded-xl border border-warning/20 bg-warning-soft px-4 py-3 text-sm text-warning">Some report data could not be loaded. Refresh the page to try again.</p>}

        <section className="mt-7 grid grid-cols-2 gap-3 lg:grid-cols-4">
          {[
            ['Orders', amount(metrics.total_orders)],
            ['Active orders', amount(metrics.active_orders)],
            ['All packages', amount(metrics.total_packages)],
            ['Awaiting direct settlement', amount(metrics.pending_settlement_count)],
          ].map(([label, value]) => (
            <div key={label} className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
              <p className="text-[10px] font-bold uppercase tracking-[0.12em] text-muted">{label}</p>
              <p className="mt-2 font-display text-3xl font-semibold tabular-nums text-heading">{Number(value).toLocaleString('en')}</p>
            </div>
          ))}
        </section>

        <section className="mt-6 grid gap-5 lg:grid-cols-2">
          <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
            <h2 className="font-display text-xl font-semibold text-heading">Confirmed sales</h2>
            <p className="mt-1 text-xs leading-5 text-muted">Platform-paid orders and direct payments explicitly confirmed by the seller, grouped by currency.</p>
            <div className="mt-5 space-y-3">
              {revenueByCurrency.map(([currency, value]) => (
                <div key={currency} className="flex items-center justify-between gap-3 rounded-xl bg-bg px-4 py-3">
                  <span className="text-sm font-semibold text-muted">{currency}</span>
                  <span className="font-display text-lg font-semibold tabular-nums text-heading">{money(amount(value), currency)}</span>
                </div>
              ))}
              {revenueByCurrency.length === 0 && <p className="rounded-xl bg-bg px-4 py-5 text-sm text-muted">No confirmed sales have been recorded yet.</p>}
            </div>
          </div>

          <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
            <h2 className="font-display text-xl font-semibold text-heading">Fulfillment status</h2>
            <p className="mt-1 text-xs leading-5 text-muted">Current seller packages by status.</p>
            <div className="mt-5 space-y-4">
              {statuses.map(([label, value]) => (
                <div key={label}>
                  <div className="mb-1.5 flex items-center justify-between text-sm">
                    <span className="font-medium text-ink">{label}</span>
                    <span className="tabular-nums text-muted">{value.toLocaleString('en')}</span>
                  </div>
                  <div className="h-2 overflow-hidden rounded-full bg-bg">
                    <div className="h-full rounded-full bg-accent" style={{ width: `${amount(metrics.total_packages) ? value / amount(metrics.total_packages) * 100 : 0}%` }} />
                  </div>
                </div>
              ))}
            </div>
          </div>
        </section>

        <section className="mt-6 rounded-2xl border border-line bg-surface p-5 sm:p-6">
          <div className="flex items-center justify-between gap-3">
            <div>
              <h2 className="font-display text-xl font-semibold text-heading">Catalogue health</h2>
              <p className="mt-1 text-xs text-muted">Stock and moderation status for your products.</p>
            </div>
            <Link href="/seller/dashboard/products" className="text-xs font-semibold text-accent hover:underline">Manage products</Link>
          </div>
          <div className="mt-5 grid grid-cols-2 gap-3 sm:grid-cols-4">
            {[
              ['All products', totalProducts.count ?? 0],
              ['Approved', approvedProducts.count ?? 0],
              ['Pending review', pendingProducts.count ?? 0],
              ['Low / out of stock', (lowStock.count ?? 0) + (outOfStock.count ?? 0)],
            ].map(([label, value]) => (
              <div key={label} className="rounded-xl bg-bg p-4">
                <p className="font-display text-2xl font-semibold tabular-nums text-heading">{Number(value).toLocaleString('en')}</p>
                <p className="mt-1 text-[10px] font-semibold uppercase tracking-wide text-muted">{label}</p>
              </div>
            ))}
          </div>
        </section>

        <section className="mt-6 overflow-hidden rounded-2xl border border-line bg-surface">
          <div className="flex items-center justify-between border-b border-line-light px-5 py-4">
            <div>
              <h2 className="font-semibold text-heading">Recent fulfillment packages</h2>
              <p className="mt-0.5 text-xs text-muted">Latest eight packages across your shop.</p>
            </div>
            <Link href="/seller/dashboard/orders" className="text-xs font-semibold text-accent hover:underline">View all orders</Link>
          </div>
          {fulfillments.length === 0 ? (
            <p className="px-5 py-8 text-sm text-muted">No fulfillment packages yet.</p>
          ) : (
            <ul className="divide-y divide-line-light">
              {fulfillments.map((item) => (
                <li key={item.fulfillment_id} className="flex flex-wrap items-center justify-between gap-3 px-5 py-4">
                  <div>
                    <p className="text-sm font-semibold text-ink">Order #{item.order_id.slice(0, 8).toUpperCase()}</p>
                    <p className="mt-1 text-xs text-muted">{new Intl.DateTimeFormat('en', { dateStyle: 'medium' }).format(new Date(item.created_at))}</p>
                    {item.tracking_number && <p className="mt-1 text-xs text-muted-2">Tracking: {item.tracking_number}</p>}
                  </div>
                  <div className="text-right">
                    <p className="text-sm font-semibold text-heading">{money(amount(item.subtotal), item.currency ?? 'ETB')}</p>
                    <span className="mt-1 inline-flex rounded-full bg-accent-soft px-2.5 py-1 text-[10px] font-semibold capitalize text-accent">{item.fulfillment_status}</span>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
