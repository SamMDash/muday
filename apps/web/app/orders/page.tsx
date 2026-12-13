import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { money } from '@/lib/catalogue';
import { formatDate, parseOrderItems, statusTone } from '@/lib/orders';
import { ORDER_STATUS_LABELS } from '@/lib/shop';
import { ChevronIcon } from '@/components/icons';
import { canAccessFullBuyerExperience } from '@/lib/membership';

export const metadata: Metadata = {
  title: 'Your orders',
  robots: { index: false, follow: false },
};

export default async function OrdersPage({
  searchParams,
}: {
  searchParams: Promise<{ placed?: string; cancelled?: string }>;
}) {
  const { placed } = await searchParams;
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/orders');
  if (!(await canAccessFullBuyerExperience(supabase, user.id))) {
    redirect('/membership-required?next=/orders');
  }

  const { data: orders } = await supabase
    .from('orders')
    .select('id, order_items, total_price, currency, status, is_paid, payment_method, created_at')
    .eq('user_id', user.id)
    .order('created_at', { ascending: false });

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page orders-page py-10 lg:py-14">
        <div className="orders-page__heading flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
              Your account
            </p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
              Orders
            </h1>
          </div>
          <Link href="/account" className="text-sm font-medium text-muted hover:text-accent">
            Back to account
          </Link>
        </div>

        {placed && (
          <p
            role="status"
            className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success"
          >
            Your order has been placed. You can view its details and current status below.
          </p>
        )}

        {!orders || orders.length === 0 ? (
          <div className="mt-10 rounded-[var(--radius)] border border-line bg-surface p-12 text-center">
            <h2 className="font-display text-2xl text-heading">No orders yet</h2>
            <p className="mx-auto mt-2 max-w-sm text-sm text-muted">
              Your orders will appear here after you complete a purchase. Open an order to review its details and status.
            </p>
            <Link
              href="/products"
              className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
            >
              Start shopping
            </Link>
          </div>
        ) : (
          <ul className="mt-8 space-y-4">
            {orders.map((order) => {
              const items = parseOrderItems(order.order_items);
              const thumbnails = items.filter((item) => item.image).slice(0, 3);
              const extra = items.length - thumbnails.length;
              return (
                <li key={order.id}>
                  <Link
                    href={`/orders/${order.id}`}
                    className="order-card group grid gap-5 rounded-[var(--radius)] border border-line bg-surface p-5 transition-all duration-200 hover:-translate-y-0.5 hover:border-accent/40 hover:shadow-[0_12px_32px_rgba(45,31,20,0.06)] sm:grid-cols-[auto_1fr_auto] sm:items-center"
                  >
                    <div className="flex -space-x-4">
                      {thumbnails.length === 0 && (
                        <span className="grid size-16 place-items-center rounded-[var(--radius-sm)] bg-surface-variant text-xs text-muted">
                          No image
                        </span>
                      )}
                      {thumbnails.map((item) => (
                        <span
                          key={item.id}
                          className="relative size-16 overflow-hidden rounded-[var(--radius-sm)] border-2 border-surface bg-surface-variant"
                        >
                          <Image
                            src={item.image!}
                            alt={item.name}
                            fill
                            sizes="64px"
                            className="object-cover"
                          />
                        </span>
                      ))}
                      {extra > 0 && (
                        <span className="grid size-16 place-items-center rounded-[var(--radius-sm)] border-2 border-surface bg-surface-variant text-xs font-semibold text-muted">
                          +{extra}
                        </span>
                      )}
                    </div>

                    <div className="min-w-0">
                      <div className="flex flex-wrap items-center gap-2">
                        <span
                          className={`rounded-full px-2.5 py-1 text-[11px] font-semibold uppercase tracking-wide ${statusTone(order.status)}`}
                        >
                          {ORDER_STATUS_LABELS[order.status ?? 'pending'] ?? 'Placed'}
                        </span>
                        <span className="text-xs text-muted-2">
                          {formatDate(order.created_at)}
                        </span>
                      </div>
                      <p className="mt-2 truncate text-sm font-medium text-ink">
                        {items.map((item) => item.name).join(', ') || 'Order'}
                      </p>
                      <p className="tnum mt-1 text-sm text-muted">
                        {money(Number(order.total_price), order.currency ?? 'ETB')} · {items.length}{' '}
                        {items.length === 1 ? 'piece' : 'pieces'}
                      </p>
                    </div>

                    <span className="flex items-center gap-1 text-sm font-semibold text-accent">
                      View <ChevronIcon className="size-4 transition-transform group-hover:translate-x-0.5" />
                    </span>
                  </Link>
                </li>
              );
            })}
          </ul>
        )}
      </main>
      <SiteFooter />
    </>
  );
}
