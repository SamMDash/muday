import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { BellIcon, ChevronIcon, HeartIcon, UserIcon } from '@/components/icons';
import { signOut } from './actions';

export const metadata: Metadata = { title: 'Your account', robots: { index: false, follow: false } };

export default async function AccountPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account');
  const [{ data: profile }, { count: unreadCount }] = await Promise.all([
    supabase.from('profiles').select('name, role').eq('id', user.id).maybeSingle(),
    supabase.from('notifications').select('id', { count: 'exact', head: true })
      .eq('user_id', user.id).eq('is_read', false),
  ]);
  const name = profile?.name || user.email?.split('@')[0] || 'there';
  const shortcuts = [
    { href: '/wishlist', label: 'Saved pieces', hint: 'Your wishlist', icon: HeartIcon },
    { href: '/account/notifications', label: 'Notifications', hint: `${unreadCount ?? 0} unread updates`, icon: BellIcon },
    { href: '/account/settings', label: 'Settings', hint: 'Your details and password', icon: UserIcon },
  ];

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page account-page py-10 lg:py-14">
        <p className="mb-3 text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · PERSONAL SPACE</p>
        <div className="flex flex-wrap items-end justify-between gap-6">
          <div className="flex items-center gap-4">
            <span className="grid size-16 place-items-center rounded-full bg-accent-soft font-display text-2xl text-accent">{name.charAt(0).toUpperCase()}</span>
            <div>
              <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">Your account</p>
              <h1 className="mt-1 font-display text-[30px] tracking-tight text-heading sm:text-[36px]">Hello, {name}</h1>
              <p className="text-sm text-muted">{user.email}</p>
            </div>
          </div>
          <form action={signOut}>
            <button type="submit" className="h-11 rounded-full border border-line px-5 text-sm font-semibold text-ink transition-colors hover:border-ink">Sign out</button>
          </form>
        </div>

        <section aria-label="Account shortcuts" className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {shortcuts.map((entry) => (
            <Link key={entry.href} href={entry.href} className="account-shortcut group rounded-[var(--radius)] border border-line bg-surface p-5 transition-all duration-200 hover:-translate-y-0.5 hover:border-accent/40 hover:shadow-[0_12px_32px_rgba(45,31,20,0.06)]">
              <entry.icon className="size-5 text-accent" />
              <p className="mt-4 flex items-center justify-between text-sm font-semibold text-heading">{entry.label}<ChevronIcon className="size-4 text-muted transition-transform group-hover:translate-x-0.5" /></p>
              <p className="mt-1 text-xs text-muted">{entry.hint}</p>
            </Link>
          ))}
        </section>

        <section className="mt-10 rounded-[var(--radius)] border border-line bg-surface p-6 sm:p-8">
          <h2 className="font-display text-2xl text-heading">Your MUDAY marketplace</h2>
          <p className="mt-2 max-w-2xl text-sm leading-6 text-muted">Save products you are interested in, contact sellers directly, and arrange any exchange independently. MUDAY provides the marketplace; it does not process product orders, payments or deliveries.</p>
          <Link href="/products" className="mt-5 inline-flex h-10 items-center rounded-full bg-accent px-5 text-xs font-semibold text-on-accent hover:bg-accent-hover">Explore products</Link>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
