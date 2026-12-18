import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { BellIcon, ChevronIcon, HeartIcon, TruckIcon, UserIcon } from '@/components/icons';
import { statusTone } from '@/lib/orders';
import { ORDER_STATUS_LABELS } from '@/lib/shop';
import { signOut } from './actions';

export const metadata: Metadata = {
  title: 'Your account',
  robots: { index: false, follow: false },
};

export default async function AccountPage({
  searchParams,
}: {
  searchParams: Promise<{ reset?: string }>;
}) {
  const { reset } = await searchParams;
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account');

  const [{ data: profile }, { data: recentOrders }, { data: address }, { count: unreadCount }] = await Promise.all([
    supabase.from('profiles').select('name, phone_number, role').eq('id', user.id).maybeSingle(),
    supabase
      .from('orders')
      .select('id, status, total_price, created_at')
      .eq('user_id', user.id)
      .order('created_at', { ascending: false })
      .limit(3),
    supabase
      .from('addresses')
      .select('full_name, address_line1, city, state, country, phone_number')
      .eq('user_id', user.id)
      .eq('is_default', true)
      .maybeSingle(),
    supabase.from('notifications').select('id', { count: 'exact', head: true })
      .eq('user_id', user.id).eq('is_read', false),
  ]);

  const name = profile?.name || user.email?.split('@')[0] || 'there';

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page account-page py-10 lg:py-14">
        <p className="mb-3 text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · PERSONAL SPACE</p>
        <div className="flex flex-wrap items-end justify-between gap-6">
          <div className="flex items-center gap-4">
            <span className="grid size-16 place-items-center rounded-full bg-accent-soft font-display text-2xl text-accent">
              {name.charAt(0).toUpperCase()}
            </span>
            <div>
              <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
                Your account
              </p>
              <h1 className="mt-1 font-display text-[30px] tracking-tight text-heading sm:text-[36px]">
                Hello, {name}
              </h1>
              <p className="text-sm text-muted">{user.email}</p>
            </div>
          </div>
          <form action={signOut}>
            <button
              type="submit"
              className="h-11 rounded-full border border-line px-5 text-sm font-semibold text-ink transition-colors hover:border-ink"
            >
              Sign out
            </button>
          </form>
        </div>

        {reset && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            Password updated — use it the next time you sign in.
          </p>
        )}

        <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5">
          {[
            { href: '/orders', label: 'Orders', hint: 'Track and manage deliveries', icon: TruckIcon },
            { href: '/wishlist', label: 'Saved pieces', hint: 'Your wishlist', icon: HeartIcon },
            { href: '/account/addresses', label: 'Addresses', hint: 'Where we deliver', icon: UserIcon },
            { href: '/account/notifications', label: 'Notifications', hint: `${unreadCount ?? 0} unread updates`, icon: BellIcon },
            { href: '/account/settings', label: 'Settings', hint: 'Your details and password', icon: UserIcon },
          ].map((entry) => (
            <Link
              key={entry.href}
              href={entry.href}
              className="account-shortcut group rounded-[var(--radius)] border border-line bg-surface p-5 transition-all duration-200 hover:-translate-y-0.5 hover:border-accent/40 hover:shadow-[0_12px_32px_rgba(45,31,20,0.06)]"
            >
              <entry.icon className="size-5 text-accent" />
              <p className="mt-4 flex items-center justify-between text-sm font-semibold text-heading">
                {entry.label}
                <ChevronIcon className="size-4 text-muted transition-transform group-hover:translate-x-0.5" />
              </p>
              <p className="mt-1 text-xs text-muted">{entry.hint}</p>
            </Link>
          ))}
        </div>

        <div className="mt-10 grid gap-6 lg:grid-cols-[1.5fr_1fr]">
          <section className="account-panel overflow-hidden rounded-[var(--radius)] border border-line bg-surface">
            <div className="flex items-center justify-between border-b border-line-light px-6 py-4">
              <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                Recent orders
              </h2>
              <Link href="/orders" className="text-xs font-semibold text-accent hover:underline">
                View all
              </Link>
            </div>
            {!recentOrders || recentOrders.length === 0 ? (
              <div className="px-6 py-10 text-center">
                <p className="text-sm text-muted">You haven&apos;t ordered yet.</p>
                <Link
                  href="/products"
                  className="mt-4 inline-flex h-10 items-center rounded-full bg-accent px-5 text-xs font-semibold text-on-accent hover:bg-accent-hover"
                >
                  Find something you love
                </Link>
              </div>
            ) : (
              <ul className="divide-y divide-line-light">
                {recentOrders.map((order) => (
                  <li key={order.id}>
                    <Link
                      href={`/orders/${order.id}`}
                      className="flex items-center justify-between gap-4 px-6 py-4 hover:bg-surface-variant/60"
                    >
                      <div>
                        <p className="text-sm font-medium text-ink">
                          #{order.id.slice(0, 8).toUpperCase()}
                        </p>
                        <p className="tnum mt-0.5 text-xs text-muted">
                          ETB {Number(order.total_price).toLocaleString()}
                        </p>
                      </div>
                      <span
                        className={`rounded-full px-2.5 py-1 text-[11px] font-semibold uppercase ${statusTone(order.status)}`}
                      >
                        {ORDER_STATUS_LABELS[order.status ?? 'pending'] ?? 'Placed'}
                      </span>
                    </Link>
                  </li>
                ))}
              </ul>
            )}
          </section>

          <section className="account-panel rounded-[var(--radius)] border border-line bg-surface p-6">
            <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
              Delivery address
            </h2>
            {address ? (
              <address className="mt-3 space-y-0.5 text-sm not-italic">
                <p className="font-medium text-ink">{address.full_name}</p>
                <p className="text-muted">{address.address_line1}</p>
                <p className="text-muted">{address.city}{address.state ? `, ${address.state}` : ''}, {address.country || 'Ethiopia'}</p>
                <p className="tnum mt-1 text-muted">{address.phone_number}</p>
              </address>
            ) : (
              <p className="mt-3 text-sm text-muted">
                No saved address yet. Add a delivery address to keep your checkout details together.
              </p>
            )}
            <Link
              href="/account/addresses"
              className="mt-4 inline-flex h-10 items-center rounded-full border border-line px-4 text-xs font-semibold text-ink hover:border-ink"
            >
              Manage addresses
            </Link>
          </section>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
