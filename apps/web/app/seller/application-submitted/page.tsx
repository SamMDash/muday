import type { Metadata } from 'next';
import Link from 'next/link';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';

export const metadata: Metadata = {
  title: 'Seller application received',
  robots: { index: false, follow: false },
};

export default async function SellerApplicationSubmittedPage({
  searchParams,
}: {
  searchParams: Promise<{ email?: string; existing?: string }>;
}) {
  const { email, existing } = await searchParams;
  return (
    <>
      <SiteHeader />
      <main id="main" className="container-page flex min-h-[60vh] max-w-2xl flex-col items-center justify-center py-16 text-center">
        <span className="grid size-16 place-items-center rounded-full bg-accent-soft text-accent" aria-hidden="true">✓</span>
        <p className="mt-6 text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">Seller onboarding</p>
        <h1 className="mt-3 font-display text-[34px] leading-tight text-heading">Your next chapter starts here.</h1>
        {existing === '1' ? (
          <p className="mt-4 max-w-lg text-sm leading-7 text-muted">
            You are already signed in. To convert an existing buyer account into a seller account, contact sellers@muday.et so the team can review the account safely.
          </p>
        ) : (
          <p className="mt-4 max-w-lg text-sm leading-7 text-muted">
            {email ? <>We received the account registration for <strong className="text-heading">{email}</strong>. Check your inbox to confirm your email address. Your seller profile will remain pending until MUDAY reviews it.</> : 'Your seller account has been created. Confirm your email address, then wait for the MUDAY team to review your shop.'}
          </p>
        )}
        <div className="mt-8 flex flex-wrap justify-center gap-3">
          <Link href="/login" className="inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover">Sign in</Link>
          <Link href="/sellers" className="inline-flex h-11 items-center rounded-full border border-line px-6 text-sm font-semibold text-heading hover:border-accent hover:text-accent">Explore makers</Link>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
