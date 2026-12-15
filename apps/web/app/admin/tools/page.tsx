import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { AdminNavigation } from '@/components/admin-navigation';
import { createClient } from '@/lib/supabase/server';
import { updateScreenshotProtection } from './actions';

export const metadata: Metadata = {
  title: 'Admin tools',
  robots: { index: false, follow: false },
};

const tools = [
  {
    href: '/admin/seller-approvals',
    title: 'Seller approvals',
    description: 'Review applications, inspect business profiles and manage seller access.',
    icon: '▦',
    label: 'Seller onboarding',
  },
  {
    href: '/admin/users',
    title: 'User management',
    description: 'Review marketplace accounts, manage roles and inspect buyer registration status.',
    icon: '◎',
    label: 'Accounts & access',
  },
  {
    href: '/admin/analytics',
    title: 'Analytics & reports',
    description: 'Monitor order activity, customer growth and inventory health.',
    icon: '⌁',
    label: 'Marketplace insight',
  },
];

export default async function AdminToolsPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; updated?: string }>;
}) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fadmin%2Ftools');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();
  if (profileError || profile?.role !== 'admin') redirect('/');

  const { data: setting, error: settingError } = await supabase
    .from('app_settings')
    .select('value, updated_at')
    .eq('key', 'screenshot_protection_enabled')
    .maybeSingle();

  const screenshotProtectionEnabled = setting == null ? true : setting.value === true;

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-[1240px] py-8 sm:py-10">
        <div className="mb-7 rounded-3xl border border-line bg-surface px-6 py-7 sm:px-8 sm:py-9">
          <p className="text-[11px] font-bold uppercase tracking-[0.2em] text-accent">MUDAY administration</p>
          <h1 className="mt-2 font-display text-3xl font-semibold tracking-tight text-heading sm:text-[38px]">Admin tools</h1>
          <p className="mt-2 max-w-2xl text-sm leading-6 text-muted">A central workspace for marketplace oversight, account administration and platform-wide controls.</p>
        </div>

        <AdminNavigation active="tools" />

        {params.error && <p role="alert" className="mb-5 rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}
        {params.updated && <p role="status" className="mb-5 rounded-xl border border-success/20 bg-success-soft px-4 py-3 text-sm text-success">Screenshot protection policy {params.updated}.</p>}

        <section>
          <div className="mb-4">
            <h2 className="font-display text-xl font-semibold text-heading">Platform administration</h2>
            <p className="mt-1 text-sm text-muted">Choose an area to manage or review.</p>
          </div>
          <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
            {tools.map((tool) => (
              <Link key={tool.href} href={tool.href} className="group rounded-2xl border border-line bg-surface p-5 transition-all hover:-translate-y-0.5 hover:border-accent/40 hover:shadow-[0_12px_32px_rgba(0,0,0,0.07)]">
                <div className="flex items-start justify-between gap-3">
                  <span className="flex size-11 items-center justify-center rounded-xl bg-accent/10 font-display text-xl font-semibold text-accent">{tool.icon}</span>
                  <span className="text-xs font-semibold text-muted transition-colors group-hover:text-accent" aria-hidden="true">↗</span>
                </div>
                <p className="mt-4 text-[10px] font-bold uppercase tracking-[0.15em] text-accent">{tool.label}</p>
                <h3 className="mt-1 font-display text-xl font-semibold text-heading">{tool.title}</h3>
                <p className="mt-2 text-sm leading-6 text-muted">{tool.description}</p>
              </Link>
            ))}
          </div>
        </section>

        <section className="mt-7 overflow-hidden rounded-2xl border border-line bg-surface">
          <div className="flex flex-col gap-4 p-5 sm:flex-row sm:items-start sm:justify-between sm:p-6">
            <div className="flex min-w-0 gap-3">
              <span className="flex size-11 shrink-0 items-center justify-center rounded-xl bg-accent/10 text-xl text-accent" aria-hidden="true">▣</span>
              <div>
                <h2 className="font-display text-xl font-semibold text-heading">Screenshot protection</h2>
                <p className="mt-1 max-w-2xl text-sm leading-6 text-muted">A global application policy that Android clients apply when they open or return to MUDAY. iOS and web do not expose an equivalent API to block screenshots.</p>
                <p className="mt-2 text-xs text-muted">{settingError ? 'The current policy could not be read.' : setting?.updated_at ? `Last updated ${new Intl.DateTimeFormat('en', { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(setting.updated_at))}` : 'Using the default policy until a stored setting is available.'}</p>
              </div>
            </div>
            <div className={`shrink-0 rounded-full px-3 py-1.5 text-xs font-bold ${screenshotProtectionEnabled ? 'bg-success-soft text-success' : 'bg-bg text-muted'}`}>
              {screenshotProtectionEnabled ? 'Enabled' : 'Disabled'}
            </div>
          </div>
          <div className="flex flex-wrap items-center justify-between gap-3 border-t border-line bg-bg px-5 py-4 sm:px-6">
            <p className="text-xs leading-5 text-muted">Changing this setting affects Android clients globally, not the current browser session.</p>
            <form action={updateScreenshotProtection} onSubmit={(event) => { if (!window.confirm(`Turn screenshot protection ${screenshotProtectionEnabled ? 'off' : 'on'} for Android app users?`)) event.preventDefault(); }}>
              <input type="hidden" name="enabled" value={screenshotProtectionEnabled ? 'false' : 'true'} />
              <button type="submit" disabled={Boolean(settingError)} className="inline-flex h-10 items-center rounded-full bg-accent px-5 text-xs font-semibold text-on-accent transition-colors hover:bg-accent-hover disabled:cursor-not-allowed disabled:opacity-50">
                {screenshotProtectionEnabled ? 'Disable protection' : 'Enable protection'}
              </button>
            </form>
          </div>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
