import type { Metadata } from 'next';
import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ArrowIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'Sell on MUDAY',
  description:
    'Join MUDAY as a verified Ethiopian maker: your own storefront, honest stock, Stripe payouts.',
};

const STEPS = [
  ['Apply', 'Send us photos of your workshop and three sample pieces.'],
  ['Get verified', 'We check materials and pricing, then open your storefront.'],
  ['Get paid', 'Orders are paid through Stripe; payouts land weekly.'],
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
          <p className="text-[11px] font-semibold uppercase tracking-[0.18em] text-accent">
            For makers
          </p>
          <h1 className="mt-3 max-w-2xl font-display text-[34px] leading-[1.1] tracking-tight text-heading sm:text-[46px]">
            Sell your work to people who know what it took.
          </h1>
          <p className="mt-4 max-w-xl text-[15px] leading-relaxed text-muted">
            MUDAY is a curated marketplace: fewer sellers, better pieces, honest
            stock counts. You set your prices and keep your own workshop.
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

          <a
            href="mailto:sellers@muday.et?subject=Applying%20to%20sell%20on%20MUDAY"
            className="mt-10 inline-flex h-12 items-center gap-2 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
          >
            Apply to sell <ArrowIcon className="size-4" />
          </a>

          <p className="mt-4 text-xs text-muted-2">
            Already selling?{' '}
            <Link href="/login" className="underline underline-offset-4 hover:text-accent">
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
