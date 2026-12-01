import type { Metadata } from 'next';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';

export const metadata: Metadata = {
  title: 'Help & delivery',
  description: 'Delivery times, returns, sizing and how to reach the MUDAY team.',
};

const FAQ = [
  ['How long does delivery take?', 'In-stock pieces ship within 48 hours. Addis Ababa arrives in 1–2 days, other regions in 3–5 days. Made-to-order dresses take 7–10 days.'],
  ['What is your returns policy?', 'You have 14 days from delivery to return any unworn piece. We include a prepaid label with every order inside Ethiopia.'],
  ['How do I know what size to order?', 'Every product page lists the maker’s own measurements. When a piece runs small we say so in the description.'],
  ['Who do I talk to about an order?', 'Write to support@muday.et with your order number and we reply within one working day.'],
];

export default async function HelpPage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main" className="container-page max-w-3xl py-14 lg:py-20">
        <h1 className="font-display text-[34px] leading-tight tracking-tight text-heading sm:text-[42px]">
          Help &amp; delivery
        </h1>
        <p className="mt-3 text-[15px] leading-relaxed text-muted">
          Everything about getting your order, changing it, or sending it back.
        </p>

        <dl className="mt-10 divide-y divide-line-light border-y border-line-light">
          {FAQ.map(([question, answer]) => (
            <div key={question} className="py-5">
              <dt className="text-sm font-semibold text-heading">{question}</dt>
              <dd className="mt-1.5 text-sm leading-relaxed text-muted">{answer}</dd>
            </div>
          ))}
        </dl>

        <p className="mt-8 text-sm text-muted">
          Still stuck? Email{' '}
          <a href="mailto:support@muday.et" className="font-medium text-accent underline underline-offset-4">
            support@muday.et
          </a>
          .
        </p>
      </main>
      <SiteFooter />
    </>
  );
}
