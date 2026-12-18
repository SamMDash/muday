import type { Metadata } from 'next';
import { redirect } from 'next/navigation';
import { SiteHeader } from '@/components/site-header';
import { AdminNavigation } from '@/components/admin-navigation';
import { SiteFooter } from '@/components/site-footer';
import { createClient } from '@/lib/supabase/server';
import { SellerApprovalsClient } from './seller-approvals-client';

export const metadata: Metadata = {
  title: 'Seller approvals',
  robots: { index: false, follow: false },
};

export default async function AdminSellerApprovalsPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; updated?: string }>;
}) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();

  if (!user) redirect('/login?next=%2Fadmin%2Fseller-approvals');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();

  if (profileError || profile?.role !== 'admin') redirect('/');

  const { data: applications, error } = await supabase
    .from('seller_profiles')
    .select(
      'id, shop_name, business_name, business_category, business_address, business_type, established_year, business_description, website, specialties, social_media, business_images, approval_status, registration_type, created_at, updated_at, profile:profiles!seller_profiles_id_fkey(id, name, display_name, email, phone_number, photo_url)',
    )
    .eq('registration_type', 'self-registered')
    .order('created_at', { ascending: false });

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-[1240px] py-8 sm:py-10">
        <div className="mb-7 rounded-3xl border border-line bg-surface px-6 py-7 sm:px-8 sm:py-9">
          <p className="text-[11px] font-bold uppercase tracking-[0.2em] text-accent">MUDAY administration</p>
          <div className="mt-2 flex flex-wrap items-end justify-between gap-4">
            <div>
              <h1 className="font-display text-3xl font-semibold tracking-tight text-heading sm:text-[38px]">Seller approvals</h1>
              <p className="mt-2 max-w-2xl text-sm leading-6 text-muted">Review self-registered businesses and manage access to the MUDAY marketplace.</p>
            </div>
            <span className="rounded-full border border-accent/20 bg-accent/5 px-3 py-1.5 text-xs font-semibold text-accent">Administrator workspace</span>
          </div>
        </div>

        <AdminNavigation active='seller-approvals' />

        {error ? (
          <p role="alert" className="mb-6 rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">Seller applications could not be loaded. Please refresh and try again.</p>
        ) : (
          <SellerApprovalsClient
            applications={(applications ?? []) as never[]}
            error={params.error}
            updated={params.updated}
          />
        )}
      </main>
      <SiteFooter />
    </>
  );
}
