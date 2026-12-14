import type { Metadata } from 'next';
import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ArrowIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'Sell on MUDAY',
  description:
    'Learn how to apply for a seller storefront on MUDAY and manage your shop.',
};

const STEPS = [
  ['Tell us about your shop', 'Introduce your business, the products you make or source, and the categories you work in.'],
  ['Share your details', 'Provide accurate contact information and any business details requested during review.'],
  ['Set up your storefront', 'Once your seller access is approved, complete your profile and prepare your product listings.'],
];

export default async function SellerPage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main">
        <section className="container-page py-14 lg:py-20">
          <div aria-hidden="true" className="mb-7 h-[3px] w-24 bg-gradient-to-r from-accent via-gold to-transparent" />
          <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">
            For independent shops
          </p>
          <h1 className="mt-3 max-w-2xl font-display text-[36px] leading-[1.08] tracking-tight text-heading sm:text-[50px]">
            Bring your collection to MUDAY.
          </h1>
          <p className="mt-4 max-w-xl text-[15px] leading-7 text-muted">
            Create a storefront for your business, present your products clearly and manage your shop through MUDAY. Start by telling us about your work.
          </p>

          <ol className="mt-12 grid gap-6 sm:grid-cols-3">
            {STEPS.map(([title, body], index) => (
              <li key={title} className="rounded-[var(--radius)] border border-line-light bg-surface p-5">
                <span className="tnum text-xs font-semibold text-accent">0{index + 1}</span>
                <h2 className="mt-2 font-sans text-base font-semibold text-heading">{title}</h2>
                <p className="mt-1.5 text-sm leading-relaxed text-muted">{body}</p>
              </li>
            ))}
          </ol>

          <Link
            href="/seller/apply"
            className="mt-10 inline-flex h-12 items-center gap-2 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover"
          >
            Apply to become a seller <ArrowIcon className="size-4" />
          </Link>
          <p className="mt-3 max-w-lg text-xs leading-relaxed text-muted-2">
            Seller applications are reviewed by MUDAY. New shops remain unpublished until approved.
            If you already have a buyer account, contact sellers@muday.et for account conversion.
          </p>

          <p className="mt-4 text-xs text-muted-2">
            Already selling?{' '}
            <Link href="/login?next=%2Fseller%2Fdashboard" className="underline underline-offset-4 hover:text-accent">
              Sign in to your seller dashboard
            </Link>
            .
          </p>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
