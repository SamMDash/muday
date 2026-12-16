import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { safeInternalPath } from '@/lib/safe-redirect';
import { BellIcon, CheckIcon, TrashIcon } from '@/components/icons';
import { deleteNotification, markAllNotificationsRead, markNotificationRead, openNotification } from './actions';

export const metadata: Metadata = {
  title: 'Notifications',
  robots: { index: false, follow: false },
};

const pageSize = 30;

function notificationHref(data: Record<string, unknown>) {
  const explicitPath = typeof data.path === 'string' ? data.path : '';
  // Chat is currently available in the mobile client, not the website.
  if (explicitPath === '/chats') return '';
  const safePath = safeInternalPath(explicitPath, '');
  if (safePath) return safePath;
  const productId = typeof data.productId === 'string' ? data.productId : '';
  if (productId) return `/product/${encodeURIComponent(productId)}`;
  const orderId = typeof data.orderId === 'string' ? data.orderId : '';
  if (orderId) return `/orders/${encodeURIComponent(orderId)}`;
  return '';
}

function labelType(value: string | null) {
  return (value || 'general').replace(/[_-]+/g, ' ').replace(/\b\w/g, (letter) => letter.toUpperCase());
}

export default async function NotificationsPage({
  searchParams,
}: {
  searchParams: Promise<{ filter?: string; page?: string; updated?: string; deleted?: string; error?: string }>;
}) {
  const params = await searchParams;
  const filter = params.filter === 'unread' ? 'unread' : 'all';
  const requestedPage = Number(params.page ?? 1);
  const currentPage = Number.isInteger(requestedPage) && requestedPage > 0 ? requestedPage : 1;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/notifications');

  let query = supabase.from('notifications')
    .select('id, title, body, type, data, is_read, created_at', { count: 'exact' })
    .eq('user_id', user.id);
  if (filter === 'unread') query = query.or('is_read.eq.false,is_read.is.null');

  const [{ data: notifications, count, error }, { count: unreadCount }] = await Promise.all([
    query.order('created_at', { ascending: false }).range((currentPage - 1) * pageSize, currentPage * pageSize - 1),
    supabase.from('notifications').select('id', { count: 'exact', head: true }).eq('user_id', user.id).or('is_read.eq.false,is_read.is.null'),
  ]);

  const total = count ?? 0;
  const totalPages = Math.max(1, Math.ceil(total / pageSize));

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="account-page container-page max-w-4xl py-10 lg:py-14">
        <nav aria-label="Breadcrumb" className="text-sm text-muted">
          <Link href="/account" className="hover:text-accent">Account</Link>
          <span aria-hidden="true"> / </span>
          <span className="text-ink">Notifications</span>
        </nav>

        <div className="mt-4 flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.18em] text-accent">YOUR UPDATES</p>
            <h1 className="mt-2 flex items-center gap-3 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
              <BellIcon className="size-7 text-accent" /> Notifications
            </h1>
            <p className="mt-2 text-sm text-muted">{unreadCount ?? 0} unread updates in your account.</p>
          </div>
          {(unreadCount ?? 0) > 0 && (
            <form action={markAllNotificationsRead}>
              <button type="submit" className="inline-flex h-10 items-center gap-2 rounded-full border border-line px-4 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent">
                <CheckIcon className="size-4" /> Mark all as read
              </button>
            </form>
          )}
        </div>

        {params.updated && <p role="status" className="mt-5 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">{params.updated === 'all' ? 'All notifications marked as read.' : 'Notification updated.'}</p>}
        {params.deleted && <p role="status" className="mt-5 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">Notification removed.</p>}
        {params.error && <p role="alert" className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}

        <nav aria-label="Notification filters" className="mt-7 flex gap-2 border-b border-line pb-3">
          <Link href="/account/notifications" aria-current={filter === 'all' ? 'page' : undefined} className={`rounded-full px-4 py-2 text-xs font-semibold transition-colors ${filter === 'all' ? 'bg-accent text-on-accent' : 'text-muted hover:bg-surface-variant hover:text-heading'}`}>All activity</Link>
          <Link href="/account/notifications?filter=unread" aria-current={filter === 'unread' ? 'page' : undefined} className={`rounded-full px-4 py-2 text-xs font-semibold transition-colors ${filter === 'unread' ? 'bg-accent text-on-accent' : 'text-muted hover:bg-surface-variant hover:text-heading'}`}>Unread ({unreadCount ?? 0})</Link>
        </nav>

        {error ? (
          <div role="alert" className="mt-6 rounded-[var(--radius)] border border-danger/20 bg-danger-soft p-6 text-sm text-danger">Your notifications could not be loaded. Refresh the page and try again.</div>
        ) : !notifications?.length ? (
          <section className="mt-8 rounded-[var(--radius)] border border-dashed border-line bg-surface p-10 text-center">
            <BellIcon className="mx-auto size-9 text-muted-2" />
            <h2 className="mt-4 font-display text-2xl text-heading">{filter === 'unread' ? 'You are all caught up' : 'No notifications yet'}</h2>
            <p className="mx-auto mt-2 max-w-sm text-sm leading-6 text-muted">{filter === 'unread' ? 'There are no unread updates at the moment.' : 'Order progress, seller messages and important account updates will appear here.'}</p>
            <Link href="/products" className="mt-6 inline-flex h-10 items-center rounded-full bg-accent px-5 text-xs font-semibold text-on-accent hover:bg-accent-hover">Explore the catalogue</Link>
          </section>
        ) : (
          <div className="mt-5 divide-y divide-line overflow-hidden rounded-[var(--radius)] border border-line bg-surface">
            {notifications.map((notification) => {
              const data = notification.data && typeof notification.data === 'object'
                ? notification.data as Record<string, unknown>
                : {};
              const href = notificationHref(data);
              return (
                <article key={notification.id} className={`flex gap-4 p-5 transition-colors sm:p-6 ${notification.is_read ? 'bg-surface' : 'bg-accent-soft/25'}`}>
                  <span className={`mt-1 size-2.5 shrink-0 rounded-full ${notification.is_read ? 'bg-transparent' : 'bg-accent'}`} aria-label={notification.is_read ? 'Read' : 'Unread'} />
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="rounded-full bg-surface-variant px-2.5 py-1 text-[10px] font-semibold uppercase tracking-wide text-muted">{labelType(notification.type)}</span>
                      {!notification.is_read && <span className="text-[10px] font-semibold uppercase tracking-wide text-accent">New</span>}
                    </div>
                    <h2 className="mt-2 text-sm font-semibold text-heading">{notification.title}</h2>
                    <p className="mt-1 whitespace-pre-wrap text-sm leading-6 text-muted">{notification.body}</p>
                    <p className="mt-2 text-[11px] text-muted-2">{new Date(notification.created_at).toLocaleString('en-ET', { dateStyle: 'medium', timeStyle: 'short' })}</p>
                    <div className="mt-3 flex flex-wrap items-center gap-3">
                      {href && !notification.is_read ? (
                        <form action={openNotification}>
                          <input type="hidden" name="id" value={notification.id} />
                          <input type="hidden" name="href" value={href} />
                          <button type="submit" className="text-xs font-semibold text-accent hover:underline">Open update</button>
                        </form>
                      ) : href ? (
                        <Link href={href} className="text-xs font-semibold text-accent hover:underline">View details</Link>
                      ) : !notification.is_read ? (
                        <form action={markNotificationRead}>
                          <input type="hidden" name="id" value={notification.id} />
                          <button type="submit" className="text-xs font-semibold text-accent hover:underline">Mark as read</button>
                        </form>
                      ) : null}
                      <form action={deleteNotification}>
                        <input type="hidden" name="id" value={notification.id} />
                        <button type="submit" className="inline-flex items-center gap-1 text-xs font-medium text-muted hover:text-danger"><TrashIcon className="size-3.5" /> Remove</button>
                      </form>
                    </div>
                  </div>
                </article>
              );
            })}
          </div>
        )}

        {totalPages > 1 && (
          <nav aria-label="Notification pages" className="mt-6 flex items-center justify-between gap-4">
            {currentPage > 1 ? <Link href={`/account/notifications?filter=${filter}&page=${currentPage - 1}`} className="text-xs font-semibold text-accent hover:underline">← Newer</Link> : <span />}
            <span className="text-xs text-muted">Page {currentPage} of {totalPages}</span>
            {currentPage < totalPages ? <Link href={`/account/notifications?filter=${filter}&page=${currentPage + 1}`} className="text-xs font-semibold text-accent hover:underline">Older →</Link> : <span />}
          </nav>
        )}
        <p className="mt-5 text-xs text-muted-2">Showing {Math.min(pageSize, total)} of {total} {filter === 'unread' ? 'unread ' : ''}notifications.</p>
      </main>
      <SiteFooter />
    </>
  );
}
