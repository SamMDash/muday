import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { AdminNavigation } from '@/components/admin-navigation';
import { createClient } from '@/lib/supabase/server';

export const metadata: Metadata = {
  title: 'Analytics and reports',
  robots: { index: false, follow: false },
};

type Row = Record<string, unknown>;

const ranges = [
  { value: '7d', label: '7 days', days: 7 },
  { value: '30d', label: '30 days', days: 30 },
  { value: '90d', label: '90 days', days: 90 },
  { value: '1y', label: '1 year', days: 365 },
  { value: 'all', label: 'All time', days: null },
] as const;

function asNumber(value: unknown) {
  const parsed = typeof value === 'number' ? value : Number(value ?? 0);
  return Number.isFinite(parsed) ? parsed : 0;
}

function asDate(value: unknown) {
  if (!value) return null;
  const date = new Date(String(value));
  return Number.isNaN(date.getTime()) ? null : date;
}

function money(value: number, currency: string) {
  try {
    return new Intl.NumberFormat('en', {
      style: 'currency',
      currency,
      maximumFractionDigits: 0,
    }).format(value);
  } catch {
    return `${currency} ${Math.round(value).toLocaleString('en')}`;
  }
}

function shortDate(value: unknown) {
  const date = asDate(value);
  return date
    ? new Intl.DateTimeFormat('en', { month: 'short', day: 'numeric' }).format(date)
    : 'Date unavailable';
}

function statusTone(status: string) {
  if (['completed', 'delivered', 'paid', 'approved'].includes(status)) return 'bg-success-soft text-success';
  if (['cancelled', 'canceled', 'rejected', 'failed', 'refunded'].includes(status)) return 'bg-danger-soft text-danger';
  return 'bg-warning-soft text-warning';
}

export default async function AdminAnalyticsPage({
  searchParams,
}: {
  searchParams: Promise<{ range?: string }>;
}) {
  const params = await searchParams;
  const range = ranges.find((item) => item.value === params.range)?.value ?? '30d';
  const selectedRange = ranges.find((item) => item.value === range)!;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fadmin%2Fanalytics');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();
  if (profileError || profile?.role !== 'admin') redirect('/');

  const [analyticsResult, engagementResult] = await Promise.all([
    supabase.rpc('get_admin_marketplace_analytics', {
      p_days: selectedRange.days ?? 0,
    }),
    supabase.rpc('get_admin_engagement_summary', {
      p_days: Math.min(selectedRange.days ?? 90, 90),
    }),
  ]);

  const analytics = analyticsResult.data && typeof analyticsResult.data === 'object'
    ? analyticsResult.data as Record<string, unknown>
    : {};
  const engagement = engagementResult.data && typeof engagementResult.data === 'object'
    ? engagementResult.data as Record<string, unknown>
    : {};
  const engagementError = engagementResult.error;
  const engagementDays = Math.min(selectedRange.days ?? 90, 90);
  const loadError = Boolean(analyticsResult.error);

  const productSummary = analytics.products && typeof analytics.products === 'object'
    ? analytics.products as Record<string, unknown>
    : {};
  const userSummary = analytics.users && typeof analytics.users === 'object'
    ? analytics.users as Record<string, unknown>
    : {};
  const ordersInPeriod = asNumber(analytics.orders_in_period);
  const newUsers = asNumber(analytics.new_users);
  const verifiedSellers = asNumber(analytics.verified_sellers);
  const totalProducts = asNumber(productSummary.total);
  const inStockCount = asNumber(productSummary.in_stock);
  const lowStockCount = asNumber(productSummary.low_stock);
  const outOfStock = asNumber(productSummary.out_of_stock);
  const buyers = asNumber(userSummary.buyers);
  const sellerCount = asNumber(userSummary.sellers);
  const admins = asNumber(userSummary.admins);
  const totalAccounts = asNumber(userSummary.total);

  const valueByCurrency = new Map<string, number>(
    Object.entries(
      analytics.order_value_by_currency && typeof analytics.order_value_by_currency === 'object'
        ? analytics.order_value_by_currency as Record<string, unknown>
        : {},
    ).map(([currency, amount]) => [currency, asNumber(amount)] as [string, number]),
  );
  const inventoryValue = new Map<string, number>(
    Object.entries(
      analytics.inventory_value_by_currency && typeof analytics.inventory_value_by_currency === 'object'
        ? analytics.inventory_value_by_currency as Record<string, unknown>
        : {},
    ).map(([currency, amount]) => [currency, asNumber(amount)] as [string, number]),
  );
  const paymentMethods = (
    Array.isArray(analytics.payment_methods) ? analytics.payment_methods : []
  ).map((entry) => {
    const item = entry && typeof entry === 'object' ? entry as Record<string, unknown> : {};
    return [String(item.method ?? 'Other'), asNumber(item.count)] as [string, number];
  });
  const lowStock = (
    Array.isArray(analytics.low_stock_products) ? analytics.low_stock_products : []
  ).map((entry) => entry && typeof entry === 'object' ? entry as Row : {})
    .map((item) => ({
      id: String(item.id ?? ''),
      name: String(item.name ?? 'Unnamed product'),
      category: String(item.category ?? 'Other'),
      stock: asNumber(item.stock),
    }));
  const dailySeries = (
    Array.isArray(analytics.daily_orders) ? analytics.daily_orders : []
  ).map((entry) => {
    const item = entry && typeof entry === 'object' ? entry as Record<string, unknown> : {};
    const date = asDate(item.date);
    return {
      key: date ? date.toISOString().slice(0, 10) : String(item.date ?? ''),
      label: date ? new Intl.DateTimeFormat('en', { weekday: 'short' }).format(date) : '—',
      count: asNumber(item.count),
    };
  });
  const recentOrders = (
    Array.isArray(analytics.recent_orders) ? analytics.recent_orders : []
  ).map((entry) => entry && typeof entry === 'object' ? entry as Row : {});
  const maxDaily = Math.max(1, ...dailySeries.map((item) => item.count));

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-[1240px] py-8 sm:py-10">
        <div className="mb-7 rounded-3xl border border-line bg-surface px-6 py-7 sm:px-8 sm:py-9">
          <p className="text-[11px] font-bold uppercase tracking-[0.2em] text-accent">MUDAY administration</p>
          <div className="mt-2 flex flex-wrap items-end justify-between gap-4">
            <div>
              <h1 className="font-display text-3xl font-semibold tracking-tight text-heading sm:text-[38px]">Analytics & reports</h1>
              <p className="mt-2 max-w-2xl text-sm leading-6 text-muted">Monitor marketplace activity, customer growth, order values and inventory health.</p>
            </div>
            <span className="rounded-full border border-accent/20 bg-accent/5 px-3 py-1.5 text-xs font-semibold text-accent">Administrator workspace</span>
          </div>
        </div>

        <AdminNavigation active="analytics" />

        <div className="mb-6 flex flex-wrap items-center justify-between gap-3">
          <p className="text-sm font-semibold text-heading">Reporting period</p>
          <div className="flex flex-wrap gap-2">
            {ranges.map((item) => (
              <Link key={item.value} href={`/admin/analytics?range=${item.value}`} aria-current={range === item.value ? 'page' : undefined} className={`inline-flex h-9 items-center rounded-full border px-3.5 text-xs font-semibold transition-colors ${range === item.value ? 'border-accent bg-accent text-on-accent' : 'border-line bg-surface text-muted hover:border-accent/40 hover:text-ink'}`}>{item.label}</Link>
            ))}
          </div>
        </div>

        {loadError ? (
          <p role="alert" className="rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">Analytics data could not be loaded. Check administrator data access and refresh the page.</p>
        ) : (
          <>
            <section className="mb-6 rounded-2xl border border-line bg-surface p-5 sm:p-6">
              <div className="flex flex-wrap items-start justify-between gap-3">
                <div>
                  <h2 className="font-display text-xl font-semibold text-heading">Product engagement</h2>
                  <p className="mt-1 text-xs text-muted">Consent-based app events · last {engagementDays} days (maximum 90)</p>
                </div>
                <span className="rounded-full border border-line px-3 py-1.5 text-xs font-medium text-muted">Live event records</span>
              </div>
              {engagementError ? (
                <p className="mt-4 text-sm text-muted">Engagement tracking is not available yet. Other marketplace reports remain available.</p>
              ) : (
                <>
                  <div className="mt-5 grid grid-cols-2 gap-3 sm:grid-cols-3">
                    <div className="rounded-xl bg-bg p-4">
                      <p className="text-[10px] font-bold uppercase tracking-wide text-muted">Events recorded</p>
                      <p className="mt-2 font-display text-2xl font-semibold tabular-nums text-heading">{asNumber(engagement.event_count).toLocaleString('en')}</p>
                    </div>
                    <div className="rounded-xl bg-bg p-4">
                      <p className="text-[10px] font-bold uppercase tracking-wide text-muted">Active users</p>
                      <p className="mt-2 font-display text-2xl font-semibold tabular-nums text-heading">{asNumber(engagement.active_users).toLocaleString('en')}</p>
                    </div>
                    <div className="col-span-2 rounded-xl bg-bg p-4 sm:col-span-1">
                      <p className="text-[10px] font-bold uppercase tracking-wide text-muted">Event categories</p>
                      <p className="mt-2 font-display text-2xl font-semibold tabular-nums text-heading">{Object.keys((engagement.events_by_type && typeof engagement.events_by_type === 'object' ? engagement.events_by_type : {}) as Record<string, unknown>).length}</p>
                    </div>
                  </div>
                  <p className="mt-3 text-[11px] leading-5 text-muted">These figures include only authenticated users who have analytics enabled. They are not estimates of total visitors or anonymous traffic.</p>
                </>
              )}
            </section>
            <section className="grid grid-cols-2 gap-3 lg:grid-cols-4">
              <div className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
                <p className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted">Orders in period</p>
                <p className="mt-2 font-display text-3xl font-semibold tabular-nums text-heading">{ordersInPeriod.toLocaleString('en')}</p>
                <p className="mt-1 text-xs text-muted">Recorded orders</p>
              </div>
              <div className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
                <p className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted">New users</p>
                <p className="mt-2 font-display text-3xl font-semibold tabular-nums text-heading">{newUsers.toLocaleString('en')}</p>
                <p className="mt-1 text-xs text-muted">Joined in selected period</p>
              </div>
              <div className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
                <p className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted">Verified sellers</p>
                <p className="mt-2 font-display text-3xl font-semibold tabular-nums text-heading">{verifiedSellers.toLocaleString('en')}</p>
                <p className="mt-1 text-xs text-muted">Approved seller profiles</p>
              </div>
              <div className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
                <p className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted">Products</p>
                <p className="mt-2 font-display text-3xl font-semibold tabular-nums text-heading">{totalProducts.toLocaleString('en')}</p>
                <p className="mt-1 text-xs text-muted">{lowStockCount} low stock · {outOfStock} out of stock</p>
              </div>
            </section>

            <section className="mt-6 grid gap-5 xl:grid-cols-[minmax(0,1.4fr)_minmax(300px,0.8fr)]">
              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div>
                    <h2 className="font-display text-xl font-semibold text-heading">Order activity</h2>
                    <p className="mt-1 text-xs text-muted">Daily order count · latest 14 days</p>
                  </div>
                  <span className="rounded-full bg-accent-soft px-3 py-1.5 text-xs font-semibold text-accent">{ordersInPeriod} in period</span>
                </div>
                <div className="mt-7 flex h-40 items-end gap-2 sm:gap-3">
                  {dailySeries.map((item) => (
                    <div key={item.key} className="flex h-full min-w-0 flex-1 flex-col items-center justify-end gap-2">
                      <span className="text-[10px] font-semibold tabular-nums text-muted">{item.count || ''}</span>
                      <div className="flex h-28 w-full items-end rounded-t-md bg-bg">
                        <div className="w-full rounded-t-md bg-accent transition-all" style={{ height: `${Math.max(item.count > 0 ? 8 : 0, item.count / maxDaily * 100)}%` }} title={`${item.count} orders`} />
                      </div>
                      <span className="text-[9px] font-medium text-muted">{item.label}</span>
                    </div>
                  ))}
                </div>
              </div>

              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <h2 className="font-display text-xl font-semibold text-heading">Recorded order value</h2>
                <p className="mt-1 text-xs leading-5 text-muted">Grouped by currency to avoid combining unlike amounts.</p>
                <div className="mt-5 space-y-3">
                  {[...valueByCurrency.entries()].sort((a, b) => b[1] - a[1]).map(([currency, amount]) => (
                    <div key={currency} className="flex items-center justify-between gap-3 rounded-xl bg-bg px-4 py-3">
                      <span className="text-sm font-semibold text-muted">{currency}</span>
                      <span className="font-display text-lg font-semibold tabular-nums text-heading">{money(amount, currency)}</span>
                    </div>
                  ))}
                  {valueByCurrency.size === 0 && <p className="rounded-xl bg-bg px-4 py-5 text-sm text-muted">No order value recorded in this period.</p>}
                </div>
                <p className="mt-4 text-[11px] leading-5 text-muted">This is the sum of stored order totals, not an accounting reconciliation of paid, refunded or cancelled orders.</p>
              </div>
            </section>

            <section className="mt-6 grid gap-5 lg:grid-cols-2">
              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <h2 className="font-display text-xl font-semibold text-heading">Marketplace users</h2>
                <p className="mt-1 text-xs text-muted">Current account distribution</p>
                <div className="mt-5 space-y-4">
                  {[
                    { label: 'Buyers', value: buyers, tone: 'bg-woven-blue' },
                    { label: 'Sellers', value: sellerCount, tone: 'bg-woven-teal' },
                    { label: 'Administrators', value: admins, tone: 'bg-accent' },
                  ].map((item) => (
                    <div key={item.label}>
                      <div className="mb-1.5 flex items-center justify-between text-sm">
                        <span className="font-medium text-ink">{item.label}</span>
                        <span className="tabular-nums text-muted">{item.value}</span>
                      </div>
                      <div className="h-2 overflow-hidden rounded-full bg-bg">
                        <div className={`h-full rounded-full ${item.tone}`} style={{ width: `${totalAccounts ? item.value / totalAccounts * 100 : 0}%` }} />
                      </div>
                    </div>
                  ))}
                </div>
                <p className="mt-5 text-xs text-muted">{totalAccounts.toLocaleString('en')} total accounts</p>
              </div>

              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <h2 className="font-display text-xl font-semibold text-heading">Inventory health</h2>
                <p className="mt-1 text-xs text-muted">Stock availability across the catalogue</p>
                <div className="mt-5 grid grid-cols-3 gap-2">
                  <div className="rounded-xl bg-bg p-3"><p className="font-display text-2xl font-semibold text-heading">{inStockCount}</p><p className="mt-1 text-[10px] font-semibold uppercase tracking-wide text-muted">In stock</p></div>
                  <div className="rounded-xl bg-warning-soft p-3"><p className="font-display text-2xl font-semibold text-warning">{lowStock.length}</p><p className="mt-1 text-[10px] font-semibold uppercase tracking-wide text-warning">Low stock</p></div>
                  <div className="rounded-xl bg-danger-soft p-3"><p className="font-display text-2xl font-semibold text-danger">{outOfStock}</p><p className="mt-1 text-[10px] font-semibold uppercase tracking-wide text-danger">Out of stock</p></div>
                </div>
                <div className="mt-4 space-y-2">
                  {[...inventoryValue.entries()].sort((a, b) => b[1] - a[1]).map(([currency, amount]) => (
                    <div key={currency} className="flex justify-between gap-3 text-sm"><span className="text-muted">Stock value · {currency}</span><span className="font-semibold tabular-nums text-ink">{money(amount, currency)}</span></div>
                  ))}
                </div>
              </div>
            </section>

            <section className="mt-6 grid gap-5 xl:grid-cols-2">
              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <h2 className="font-display text-xl font-semibold text-heading">Recent orders</h2>
                <div className="mt-4 divide-y divide-line">
                  {recentOrders.map((order, index) => {
                    const id = String(order.id ?? `order-${index + 1}`);
                    const status = String(order.status ?? order.order_status ?? 'pending').toLowerCase();
                    const currency = String(order.currency ?? 'ETB').toUpperCase();
                    return (
                      <div key={id} className="flex items-center justify-between gap-3 py-3 first:pt-0 last:pb-0">
                        <div className="min-w-0">
                          <p className="truncate text-sm font-semibold text-ink">Order #{id.slice(0, 8)}</p>
                          <p className="mt-1 text-xs text-muted">{shortDate(order.created_at ?? order.createdAt)}</p>
                        </div>
                        <div className="shrink-0 text-right">
                          <p className="text-sm font-semibold tabular-nums text-heading">{money(asNumber(order.total_price ?? order.totalPrice), currency)}</p>
                          <span className={`mt-1 inline-flex rounded-full px-2 py-0.5 text-[10px] font-bold capitalize ${statusTone(status)}`}>{status}</span>
                        </div>
                      </div>
                    );
                  })}
                  {recentOrders.length === 0 && <p className="py-6 text-sm text-muted">No orders found in this period.</p>}
                </div>
              </div>

              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <h2 className="font-display text-xl font-semibold text-heading">Payment methods</h2>
                <p className="mt-1 text-xs text-muted">Recorded orders by payment method</p>
                <div className="mt-5 space-y-4">
                  {paymentMethods.map(([method, count]) => (
                    <div key={method}>
                      <div className="mb-1.5 flex items-center justify-between gap-3 text-sm">
                        <span className="truncate font-medium text-ink">{method}</span>
                        <span className="shrink-0 tabular-nums text-muted">{count}</span>
                      </div>
                      <div className="h-2 overflow-hidden rounded-full bg-bg">
                        <div className="h-full rounded-full bg-accent" style={{ width: `${ordersInPeriod ? count / ordersInPeriod * 100 : 0}%` }} />
                      </div>
                    </div>
                  ))}
                  {paymentMethods.length === 0 && <p className="rounded-xl bg-bg px-4 py-5 text-sm text-muted">No payment method records in this period.</p>}
                </div>
              </div>

              <div className="rounded-2xl border border-line bg-surface p-5 sm:p-6">
                <h2 className="font-display text-xl font-semibold text-heading">Stock requiring attention</h2>
                <div className="mt-4 space-y-3">
                  {lowStock.slice(0, 6).map((item) => (
                    <div key={item.id} className="flex items-center justify-between gap-3 rounded-xl bg-bg px-3.5 py-3">
                      <div className="min-w-0"><p className="truncate text-sm font-semibold text-ink">{item.name}</p><p className="mt-0.5 truncate text-xs text-muted">{item.category}</p></div>
                      <span className="shrink-0 rounded-full bg-warning-soft px-2.5 py-1 text-xs font-bold text-warning">{item.stock} left</span>
                    </div>
                  ))}
                  {lowStock.length === 0 && <p className="rounded-xl bg-bg px-4 py-5 text-sm text-muted">No low-stock products require attention.</p>}
                  {outOfStock > 0 && <p className="text-xs font-semibold text-danger">{outOfStock} products are currently out of stock.</p>}
                </div>
              </div>
            </section>

            <p className="mt-6 text-[11px] leading-5 text-muted">Analytics are calculated from the current Supabase records available to the administrator session. Order totals are grouped by currency and are not reconciled against payment settlement records.</p>
          </>
        )}
      </main>
      <SiteFooter />
    </>
  );
}
