import type { Metadata } from 'next';
import { redirect } from 'next/navigation';
import { SiteHeader } from '@/components/site-header';
import { AdminNavigation } from '@/components/admin-navigation';
import { SiteFooter } from '@/components/site-footer';
import { createClient } from '@/lib/supabase/server';
import { AdminUsersClient } from './admin-users-client';

export const metadata: Metadata = {
  title: 'User management',
  robots: { index: false, follow: false },
};

export default async function AdminUsersPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; updated?: string }>;
}) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();

  if (!user) redirect('/login?next=%2Fadmin%2Fusers');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();

  if (profileError || profile?.role !== 'admin') redirect('/');

  const { data: users, error } = await supabase
    .from('profiles')
    .select('*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)')
    .order('created_at', { ascending: false });

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-[1240px] py-8 sm:py-10">
        <div className="mb-7 rounded-3xl border border-line bg-surface px-6 py-7 sm:px-8 sm:py-9">
          <p className="text-[11px] font-bold uppercase tracking-[0.2em] text-accent">MUDAY administration</p>
          <div className="mt-2 flex flex-wrap items-end justify-between gap-4">
            <div>
              <h1 className="font-display text-3xl font-semibold tracking-tight text-heading sm:text-[38px]">User management</h1>
              <p className="mt-2 max-w-2xl text-sm leading-6 text-muted">Manage marketplace accounts, role assignments and buyer registration status.</p>
            </div>
            <span className="rounded-full border border-accent/20 bg-accent/5 px-3 py-1.5 text-xs font-semibold text-accent">Administrator workspace</span>
          </div>
        </div>

        <AdminNavigation active='users' />

        {error ? (
          <p role="alert" className="rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">User accounts could not be loaded. Please refresh and try again.</p>
        ) : (
          <AdminUsersClient
            users={(users ?? []) as never[]}
            currentUserId={user.id}
            error={params.error}
            updated={params.updated}
          />
        )}
      </main>
      <SiteFooter />
    </>
  );
}
