import type { Metadata } from 'next';
import Link from 'next/link';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { getViewer } from '@/lib/auth';

export const metadata: Metadata = {
  title: 'Size guide',
  description: 'Measurements for habesha dresses, chiffon and leather goods on MUDAY.',
};

const DRESS = [
  ['XS', '80–84', '62–66', '88–92', '150'],
  ['S', '85–89', '67–71', '93–97', '152'],
  ['M', '90–94', '72–76', '98–102', '154'],
  ['L', '95–100', '77–82', '103–108', '156'],
  ['XL', '101–107', '83–89', '109–115', '158'],
];

const SHOE = [
  ['36', '22.5'],
  ['37', '23.2'],
  ['38', '24.0'],
  ['39', '24.8'],
  ['40', '25.5'],
  ['41', '26.2'],
  ['42', '27.0'],
];

export default async function SizeGuidePage() {
  const user = await getViewer();

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-12 lg:py-16">
        <header className="max-w-3xl rounded-[var(--radius)] border border-line bg-surface p-6 sm:p-8">
          <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
            Fit and care
          </p>
          <h1 className="mt-2 font-display text-[32px] leading-tight tracking-tight text-heading sm:text-[40px]">
            Size guide
          </h1>
          <p className="mt-3 text-sm leading-relaxed text-muted">
            Ethiopian habesha dresses are often cut generously and finished to order,
            so measurements matter more than the letter on the label. Measure over the
            underwear you&apos;d wear beneath the piece, keep the tape level and
            don&apos;t pull it tight.
          </p>
        </div>

        <section className="mt-10" aria-labelledby="dress-sizes">
          <h2 id="dress-sizes" className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
            Dresses & chiffon (cm)
          </h2>
          <div className="mt-4 overflow-x-auto rounded-[var(--radius)] border border-line bg-surface shadow-[0_8px_28px_rgba(48,35,24,0.035)]">
            <table className="w-full min-w-[520px] border-collapse text-sm">
              <thead>
                <tr className="bg-surface-variant text-left text-xs uppercase tracking-wide text-muted">
                  <th scope="col" className="px-4 py-3 font-semibold">Size</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Bust</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Waist</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Hip</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Length</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-line-light bg-surface">
                {DRESS.map((row) => (
                  <tr key={row[0]}>
                    {row.map((cell, index) => (
                      <td
                        key={index}
                        className={`tnum px-4 py-3 ${index === 0 ? 'font-semibold text-heading' : 'text-muted'}`}
                      >
                        {cell}
                      </td>
                    ))}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>

        <section className="mt-10" aria-labelledby="shoe-sizes">
          <h2 id="shoe-sizes" className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
            Shoes & leather sandals (EU)
          </h2>
          <div className="mt-4 max-w-sm overflow-x-auto rounded-[var(--radius)] border border-line bg-surface shadow-[0_8px_28px_rgba(48,35,24,0.035)]">
            <table className="w-full border-collapse text-sm">
              <thead>
                <tr className="bg-surface-variant text-left text-xs uppercase tracking-wide text-muted">
                  <th scope="col" className="px-4 py-3 font-semibold">EU size</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Foot length (cm)</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-line-light bg-surface">
                {SHOE.map((row) => (
                  <tr key={row[0]}>
                    <td className="tnum px-4 py-3 font-semibold text-heading">{row[0]}</td>
                    <td className="tnum px-4 py-3 text-muted">{row[1]}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>

        <div className="mt-10 grid gap-4 sm:grid-cols-2">
          <div className="rounded-[var(--radius)] border border-line bg-surface p-6">
            <h2 className="text-sm font-semibold text-heading">Between two sizes?</h2>
            <p className="mt-2 text-sm leading-relaxed text-muted">
              Size up for hand-woven cotton, which has little stretch. For chiffon,
              stay with your usual size — it drapes rather than clings.
            </p>
          </div>
          <div className="rounded-[var(--radius)] border border-line bg-surface p-6">
            <h2 className="text-sm font-semibold text-heading">Need a custom fit?</h2>
            <p className="mt-2 text-sm leading-relaxed text-muted">
              Many makers take custom measurements at no extra cost. Message the shop
              from the product page before ordering, or{' '}
              <Link href="/help" className="font-semibold text-accent hover:underline">
                contact support
              </Link>{' '}
              for general guidance.
            </p>
          </div>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
