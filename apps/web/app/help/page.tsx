import type { Metadata } from 'next';
import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';

export const metadata: Metadata = {
  title: 'Marketplace help',
  description: 'How to browse MUDAY, contact independent sellers and arrange exchanges directly.',
};

const FAQ = [
  ['How does MUDAY work?', 'MUDAY is a marketplace that helps buyers discover products and connect with independent sellers. You can save products in your bag or wishlist, then contact each seller directly to discuss the listing.'],
  ['Does MUDAY process product payments or provide delivery?', 'No. MUDAY does not process product payments, arrange delivery, manage orders or handle handovers. Buyers and sellers agree on payment and exchange arrangements independently.'],
  ['How do I confirm availability?', 'Open the product listing and contact the seller using the available chat, phone or WhatsApp options. Confirm that the item is still available before making arrangements.'],
  ['Can I negotiate the price?', 'Listings marked “Negotiable” indicate that the seller is open to discussing the asking price. Contact the seller to agree on the final price.'],
  ['What is the bag for?', 'Your bag is a shortlist of products you are interested in. It is not an order and does not reserve stock or initiate payment. You can keep items there while you contact sellers.'],
  ['Are product reviews verified purchases?', 'Reviews are community-submitted feedback. MUDAY does not verify that a reviewer purchased a product through the platform. A Verified Seller badge refers to seller verification, not a verified purchase.'],
];

export default async function HelpPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-12 lg:py-16">
        <header className="max-w-3xl">
          <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Marketplace support</p>
          <h1 className="mt-3 font-display text-[36px] leading-tight tracking-tight text-heading sm:text-[46px]">How MUDAY works</h1>
          <p className="mt-4 max-w-2xl text-[15px] leading-7 text-muted">MUDAY brings buyers and independent sellers together. Explore listings, ask sellers questions and arrange exchanges directly with them.</p>
          <nav aria-label="Help topics" className="mt-6 flex flex-wrap gap-2 text-xs font-semibold">
            <a href="#questions" className="rounded-full border border-line px-4 py-2 text-ink transition-colors hover:border-accent hover:text-accent">Common questions</a>
            <a href="#contact-sellers" className="rounded-full border border-line px-4 py-2 text-ink transition-colors hover:border-accent hover:text-accent">Contact sellers</a>
            <a href="#safe-exchange" className="rounded-full border border-line px-4 py-2 text-ink transition-colors hover:border-accent hover:text-accent">Safe exchange</a>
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

            <section id="contact-sellers" className="mt-12 scroll-mt-28 rounded-[var(--radius)] border border-line bg-surface p-6 sm:p-7">
              <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Direct communication</p>
              <h2 className="mt-2 font-display text-2xl text-heading">Contact the seller</h2>
              <p className="mt-3 text-sm leading-6 text-muted">Open a product to see the seller’s available contact options. Ask about the item, confirm availability and agree on the final price and exchange details before meeting.</p>
              <Link href="/products" className="mt-4 inline-flex h-11 items-center justify-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Browse products</Link>
            </section>

            <section id="safe-exchange" className="mt-6 scroll-mt-28 rounded-[var(--radius)] border border-line bg-surface p-6 sm:p-7">
              <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Buyer awareness</p>
              <h2 className="mt-2 font-display text-2xl text-heading">Arrange exchanges carefully</h2>
              <ul className="mt-3 list-disc space-y-2 pl-5 text-sm leading-6 text-muted">
                <li>Confirm the product condition, availability and agreed price directly with the seller.</li>
                <li>Agree on a suitable exchange location and inspect the item before completing the exchange.</li>
                <li>Use your own judgement when choosing payment methods; MUDAY does not hold or transfer product payments.</li>
                <li>Use the product or seller reporting controls if you encounter misleading or suspicious listings.</li>
              </ul>
            </section>
          </div>

          <aside className="h-fit space-y-4 lg:sticky lg:top-32">
            <section className="rounded-[var(--radius)] border border-line bg-surface p-6">
              <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Your selection</p>
              <h2 className="mt-2 font-display text-xl text-heading">Keep products together</h2>
              <p className="mt-2 text-sm leading-6 text-muted">Save interesting listings in your bag or wishlist while you compare products and speak with sellers.</p>
              <div className="mt-5 flex flex-col gap-2">
                <Link href="/cart" className="inline-flex h-11 items-center justify-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Open your bag</Link>
                <Link href="/wishlist" className="inline-flex h-11 items-center justify-center rounded-full border border-line px-5 text-sm font-semibold text-ink transition-colors hover:border-accent hover:text-accent">Open wishlist</Link>
              </div>
            </section>
            <section className="rounded-[var(--radius)] border border-line-light bg-surface-variant p-6">
              <h2 className="text-sm font-semibold text-heading">Selling on MUDAY</h2>
              <p className="mt-2 text-xs leading-5 text-muted">Independent sellers manage their own listings and communicate directly with interested buyers.</p>
              <Link href="/seller" className="mt-3 inline-flex text-xs font-semibold text-accent underline-offset-4 hover:underline">Seller information</Link>
            </section>
          </aside>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
