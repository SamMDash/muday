import type { Metadata } from 'next';
import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';

export const metadata: Metadata = {
  title: 'Help centre',
  description: 'Guidance for MUDAY orders, product details, sizing and checkout.',
};

const FAQ = [
  ['Where can I check my order status?', 'Open Orders from your account to review the latest status and details recorded for each order. A carrier tracking reference is shown only when one is available for that order.'],
  ['How can I learn about an item’s materials and craftsmanship?', 'Review the individual product description and seller information. Materials, construction methods and origin can vary between listings.'],
  ['Can I request a different size or custom measurements?', 'Check the product listing and size guide first. If a seller contact option is available on the listing, confirm sizing and customization details before placing your order.'],
  ['Which payment methods are available?', 'The payment options shown during checkout are the options currently available for that order. Availability can vary by checkout channel.'],
  ['How do returns and exchanges work?', 'Review the current Terms of Service and any product-specific conditions before ordering. If an order has an issue, start with the order details in your account.'],
];

export default async function HelpPage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-12 lg:py-16">
        <header className="max-w-3xl">
          <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Customer care</p>
          <h1 className="mt-3 font-display text-[36px] leading-tight tracking-tight text-heading sm:text-[46px]">
            Help centre
          </h1>
          <p className="mt-4 max-w-2xl text-[15px] leading-7 text-muted">
            Clear information about orders, product details, sizing and checkout. Order-specific information is shown in your account.
          </p>
          <nav aria-label="Help topics" className="mt-6 flex flex-wrap gap-2 text-xs font-semibold">
            <a href="#questions" className="rounded-full border border-line px-4 py-2 text-ink transition-colors hover:border-accent hover:text-accent">Common questions</a>
            <a href="#delivery" className="rounded-full border border-line px-4 py-2 text-ink transition-colors hover:border-accent hover:text-accent">Delivery</a>
            <a href="#returns" className="rounded-full border border-line px-4 py-2 text-ink transition-colors hover:border-accent hover:text-accent">Returns</a>
          </nav>
        </header>

        <div className="mt-12 grid gap-10 lg:grid-cols-[minmax(0,1fr)_300px] lg:gap-16">
          <div className="min-w-0">
            <section id="questions" aria-labelledby="faq-heading" className="scroll-mt-28">
              <div className="flex items-end justify-between gap-4 border-b border-line pb-3">
                <h2 id="faq-heading" className="text-xs font-semibold uppercase tracking-[0.16em] text-heading">Common questions</h2>
                <span className="text-xs text-muted">{FAQ.length} topics</span>
              </div>
              <dl className="divide-y divide-line-light border-b border-line-light">
                {FAQ.map(([question, answer]) => (
                  <div key={question} className="py-5">
                    <dt className="text-sm font-semibold text-heading">{question}</dt>
                    <dd className="mt-2 max-w-2xl text-sm leading-6 text-muted">{answer}</dd>
                  </div>
                ))}
              </dl>
            </section>

            <section id="delivery" className="mt-12 scroll-mt-28 rounded-[var(--radius)] border border-line bg-surface p-6 sm:p-7">
              <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Before you order</p>
              <h2 className="mt-2 font-display text-2xl text-heading">Delivery information</h2>
              <p className="mt-3 text-sm leading-6 text-muted">
                Delivery availability, charges and any applicable estimates are presented during checkout for the selected address and items. Review the order summary before confirming your purchase.
              </p>
            </section>

            <section id="returns" className="mt-6 scroll-mt-28 rounded-[var(--radius)] border border-line bg-surface p-6 sm:p-7">
              <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Order changes</p>
              <h2 className="mt-2 font-display text-2xl text-heading">Returns and exchanges</h2>
              <p className="mt-3 text-sm leading-6 text-muted">
                Return and exchange conditions are governed by the current Terms of Service and any product-specific information shown before purchase. Check those details before placing an order.
              </p>
              <Link href="/terms" className="mt-4 inline-flex text-sm font-semibold text-accent underline-offset-4 hover:underline">
                Read the Terms of Service
              </Link>
            </section>
          </div>

          <aside className="h-fit space-y-4 lg:sticky lg:top-32">
            <section className="rounded-[var(--radius)] border border-line bg-surface p-6">
              <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Your account</p>
              <h2 className="mt-2 font-display text-xl text-heading">Need help with an order?</h2>
              <p className="mt-2 text-sm leading-6 text-muted">
                Open your order history to review its current status and the information available for that purchase.
              </p>
              <Link href="/orders" className="mt-5 inline-flex h-11 w-full items-center justify-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">
                View orders
              </Link>
            </section>
            <section className="rounded-[var(--radius)] border border-line-light bg-surface-variant p-6">
              <h2 className="text-sm font-semibold text-heading">Product questions</h2>
              <p className="mt-2 text-xs leading-5 text-muted">
                Product specifications and seller information are provided on each listing. Check the listing before purchase for the most relevant details.
              </p>
              <Link href="/products" className="mt-3 inline-flex text-xs font-semibold text-accent underline-offset-4 hover:underline">
                Browse products
              </Link>
            </section>
          </aside>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
