import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { canAccessFullBuyerExperience } from '@/lib/membership';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';

export const metadata: Metadata = {
  title: 'Buyer membership required',
  robots: { index: false, follow: false },
};

export default async function MembershipRequiredPage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) redirect('/login?next=/membership-required');

  if (await canAccessFullBuyerExperience(supabase, user.id)) {
    redirect('/account');
  }

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page flex min-h-[65vh] items-center justify-center py-14">
        <section className="w-full max-w-xl rounded-[var(--radius)] border border-line bg-surface p-8 text-center sm:p-10">
          <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
            MUDAY buyer access
          </p>
          <h1 className="mt-3 font-display text-3xl tracking-tight text-heading">
            Unlock the full buyer experience
          </h1>
          <p className="mt-4 text-sm leading-relaxed text-muted">
            Full buyer access requires an active annual membership. Complete the
            membership purchase in the MUDAY iOS or Android app using this same
            account. Once Apple or Google verifies the purchase, your membership
            will sync to the web.
          </p>
          <p className="mt-3 text-sm leading-relaxed text-muted">
            Already purchased? Sign in with the same MUDAY account and choose
            <strong> Restore Purchases</strong> in the mobile app.
          </p>
          <div className="mt-7 flex flex-col justify-center gap-3 sm:flex-row">
            <Link
              href="/products"
              className="inline-flex h-11 items-center justify-center rounded-full border border-line px-6 text-sm font-semibold text-ink hover:border-accent"
            >
              Continue browsing
            </Link>
            <Link
              href="/account"
              className="inline-flex h-11 items-center justify-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
            >
              My account
            </Link>
          </div>
          <p className="mt-6 text-xs leading-relaxed text-muted">
            MUDAY does not collect payment for physical products in the current
            release. Buyers and sellers arrange product payment directly.
          </p>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
