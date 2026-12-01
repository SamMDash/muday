import type { Metadata } from 'next';
import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { CheckIcon, ShieldIcon, TruckIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'Help & delivery',
  description: 'Delivery times, returns, payments, sizing and how to reach the MUDAY team.',
};

const FAQ = [
  ['How long does delivery take?', 'In-stock pieces ship within 48 hours. Addis Ababa arrives in 1–2 days, other regions in 3–5 days. Made-to-order dresses take 7–10 days.'],
  ['How do I pay?', 'Cash on delivery or bank transfer. Send the transfer reference and we mark the order paid the same day. Card payment is available in the MUDAY mobile app.'],
  ['What is your returns policy?', 'You have 7 days from delivery to return any unworn piece with its tags on. We include a prepaid label with every order inside Ethiopia.'],
  ['How do I know what size to order?', 'Our size guide lists bust, waist, hip and length in centimetres. Made-to-order pieces can be cut to your measurements at no extra cost — message the shop before ordering.'],
  ['Who do I talk to about an order?', 'Write to support@muday.et with your order number and we reply within one working day.'],
  ['Can I change an order after placing it?', 'Yes, while it is still marked “Placed”. Open the order from your account and cancel it, then order again — or email us and we adjust it for you.'],
];

const DELIVERY = [
  ['Addis Ababa', '1–2 days', '150 ETB'],
  ['Other regions', '3–5 days', '250 ETB'],
  ['Free delivery', 'All regions', 'Orders over 5,000 ETB'],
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
        <div className="max-w-3xl">
          <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
            Help centre
          </p>
          <h1 className="mt-2 font-display text-[34px] leading-tight tracking-tight text-heading sm:text-[42px]">
            Help &amp; delivery
          </h1>
          <p className="mt-3 text-[15px] leading-relaxed text-muted">
            Everything about getting your order, changing it, or sending it back.
            Jump to{' '}
            <a href="#delivery" className="font-medium text-accent underline underline-offset-4">delivery</a>,{' '}
            <a href="#returns" className="font-medium text-accent underline underline-offset-4">returns</a> or{' '}
            <a href="#contact" className="font-medium text-accent underline underline-offset-4">contact</a>.
          </p>
        </div>

        <div className="mt-12 grid gap-10 lg:grid-cols-[1fr_320px] lg:gap-16">
          <div className="min-w-0">
            <section aria-labelledby="faq">
              <h2 id="faq" className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                Common questions
              </h2>
              <dl className="mt-4 divide-y divide-line-light border-y border-line-light">
                {FAQ.map(([question, answer]) => (
                  <div key={question} className="py-5">
                    <dt className="text-sm font-semibold text-heading">{question}</dt>
                    <dd className="mt-1.5 text-sm leading-relaxed text-muted">{answer}</dd>
                  </div>
                ))}
              </dl>
            </section>

            <section id="delivery" className="mt-12 scroll-mt-32">
              <h2 className="flex items-center gap-2 text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                <TruckIcon className="size-4 text-accent" /> Delivery
              </h2>
              <div className="mt-4 overflow-x-auto rounded-[var(--radius)] border border-line">
                <table className="w-full min-w-[420px] border-collapse text-sm">
                  <thead>
                    <tr className="bg-surface-variant text-left text-xs uppercase tracking-wide text-muted">
                      <th scope="col" className="px-4 py-3 font-semibold">Where</th>
                      <th scope="col" className="px-4 py-3 font-semibold">How long</th>
                      <th scope="col" className="px-4 py-3 font-semibold">Cost</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-line-light bg-surface">
                    {DELIVERY.map((row) => (
                      <tr key={row[0]}>
                        <td className="px-4 py-3 font-medium text-ink">{row[0]}</td>
                        <td className="px-4 py-3 text-muted">{row[1]}</td>
                        <td className="tnum px-4 py-3 text-muted">{row[2]}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>

            <section id="returns" className="mt-12 scroll-mt-32">
              <h2 className="flex items-center gap-2 text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                <ShieldIcon className="size-4 text-accent" /> Returns in three steps
              </h2>
              <ol className="mt-4 space-y-3">
                {[
                  'Open the order in your account and choose “Get help with this order”.',
                  'We email a prepaid label — pack the piece unworn with its tags on.',
                  'Hand it to the courier or drop it at any partner branch. Refunds land within 3 working days.',
                ].map((step, index) => (
                  <li key={step} className="flex gap-3 rounded-[var(--radius-sm)] border border-line bg-surface p-4 text-sm text-muted">
                    <span className="grid size-6 shrink-0 place-items-center rounded-full bg-accent text-[11px] font-bold text-on-accent">
                      {index + 1}
                    </span>
                    {step}
                  </li>
                ))}
              </ol>
              <p className="mt-4 flex items-start gap-2 text-xs text-muted">
                <CheckIcon className="mt-0.5 size-3.5 shrink-0 text-accent" />
                Made-to-order and custom-measured pieces are final sale unless faulty.
              </p>
            </section>
          </div>

          <aside id="contact" className="h-fit scroll-mt-32 space-y-4 lg:sticky lg:top-36">
            <div className="rounded-[var(--radius)] border border-line bg-surface p-6">
              <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                Contact us
              </h2>
              <p className="mt-3 text-sm leading-relaxed text-muted">
                Real people, Monday to Saturday, 9am–6pm EAT. We reply within one
                working day.
              </p>
              <a
                href="mailto:support@muday.et"
                className="mt-4 flex h-11 items-center justify-center rounded-full bg-accent text-sm font-semibold text-on-accent hover:bg-accent-hover"
              >
                support@muday.et
              </a>
              <a
                href="tel:+251900000000"
                className="mt-2 flex h-11 items-center justify-center rounded-full border border-line text-sm font-semibold text-ink hover:border-ink"
              >
                +251 90 000 0000
              </a>
            </div>

            <div className="rounded-[var(--radius)] border border-line bg-surface p-6 text-sm">
              <p className="font-semibold text-heading">Looking for an order?</p>
              <p className="mt-1 text-xs text-muted">
                Sign in to see tracking and start a return.
              </p>
              <Link
                href="/orders"
                className="mt-3 inline-flex h-10 items-center rounded-full border border-line px-4 text-xs font-semibold text-ink hover:border-ink"
              >
                Track an order
              </Link>
            </div>
          </aside>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
