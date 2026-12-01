import Image from 'next/image';
import Link from 'next/link';
import type { Metadata } from 'next';
import { createClient } from '@/lib/supabase/server';
import { getCategoryCounts, getFeaturedProducts } from '@/lib/data/products';
import { CATEGORIES } from '@/lib/catalogue';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { SectionHeading } from '@/components/section-heading';
import { ProductTile } from '@/components/product-tile';
import { ArrowIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'MUDAY — Authentic Ethiopian marketplace',
  description:
    'Hand-picked habesha dresses, chiffon, leather and jewellery from verified Ethiopian makers. Honest stock, fair prices, fast delivery.',
};

export const revalidate = 120;

const CATEGORY_IMAGE: Record<string, string> = {
  'habesha-dress': '/images/kemis.png',
  chiffon: '/images/chiffon.png',
  leather: '/images/leather.png',
  jewelries: '/images/jewellery.png',
  others: '/images/mesob.png',
};

export default async function HomePage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  const [products, counts] = await Promise.all([
    getFeaturedProducts(8),
    getCategoryCounts(),
  ]);

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main">
        {/* ── Hero ─────────────────────────────────────────────────────── */}
        <section className="border-b border-line-light bg-bg">
          <div className="container-page grid items-center gap-10 py-14 lg:grid-cols-[1.05fr_1fr] lg:gap-16 lg:py-20">
            <div>
              <p className="mb-5 inline-flex items-center gap-2 rounded-full border border-line bg-surface px-3 py-1.5 text-[11px] font-semibold uppercase tracking-[0.16em] text-accent">
                <span className="size-1.5 rounded-full bg-accent" />
                Woven in Ethiopia
              </p>
              <h1 className="font-display text-[38px] leading-[1.05] tracking-tight text-heading sm:text-[52px] lg:text-[58px]">
                Wear the work
                <br />
                of our hands.
              </h1>
              <p className="mt-5 max-w-[46ch] text-[15px] leading-relaxed text-muted sm:text-base">
                Habesha dresses, hand-finished chiffon, vegetable-tanned leather
                and filigree jewellery — bought directly from verified Ethiopian
                makers, with stock you can actually trust.
              </p>

              <div className="mt-8 flex flex-wrap items-center gap-3">
                <Link
                  href="/products"
                  className="group inline-flex h-12 items-center gap-2 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed"
                >
                  Shop the collection
                  <ArrowIcon className="size-4 transition-transform duration-200 group-hover:translate-x-0.5" />
                </Link>
                <Link
                  href="/products/habesha-dress"
                  className="inline-flex h-12 items-center rounded-full border border-line bg-surface px-6 text-sm font-semibold text-ink transition-colors hover:border-muted-2/60 hover:bg-surface-variant"
                >
                  Explore habesha
                </Link>
              </div>

              <dl className="mt-10 grid max-w-md grid-cols-3 gap-4 border-t border-line-light pt-6">
                {[
                  ['Verified', 'makers'],
                  ['Free', 'returns'],
                  ['Stripe', 'checkout'],
                ].map(([strong, rest]) => (
                  <div key={rest}>
                    <dt className="text-sm font-semibold text-heading">{strong}</dt>
                    <dd className="text-xs uppercase tracking-[0.1em] text-muted-2">
                      {rest}
                    </dd>
                  </div>
                ))}
              </dl>
            </div>

            <div className="relative">
              <div className="relative aspect-[5/4] overflow-hidden rounded-[var(--radius-lg)] bg-surface-variant shadow-2 lg:aspect-[6/5]">
                <Image
                  src="/images/kemis.png"
                  alt="Three handwoven habesha kemis dresses with embroidered tilet borders"
                  fill
                  priority
                  sizes="(max-width: 1024px) 100vw, 620px"
                  className="object-cover"
                />
              </div>
              <div className="absolute -bottom-5 left-4 rounded-[var(--radius)] border border-line bg-surface px-4 py-3 shadow-2 sm:left-8">
                <p className="text-[11px] uppercase tracking-[0.14em] text-muted-2">
                  This week
                </p>
                <p className="mt-0.5 text-sm font-semibold text-heading">
                  {products.length > 0
                    ? `${products.length} new pieces from ${new Set(products.map((p) => p.brand ?? 'MUDAY')).size} makers`
                    : 'Fresh drops every Thursday'}
                </p>
              </div>
            </div>
          </div>
        </section>

        {/* ── Categories ───────────────────────────────────────────────── */}
        <section className="bg-bg py-14 lg:py-20">
          <div className="container-page">
            <SectionHeading
              eyebrow="Browse"
              title="Shop by craft"
              action={
                <Link
                  href="/products"
                  className="inline-flex items-center gap-1.5 text-sm font-medium text-accent hover:text-accent-hover"
                >
                  All categories <ArrowIcon className="size-3.5" />
                </Link>
              }
            />

            <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-5 lg:gap-4">
              {CATEGORIES.map((category, index) => {
                const count = counts[category.code] ?? 0;
                return (
                  <li
                    key={category.slug}
                    className={index === 0 ? 'col-span-2 sm:col-span-1' : ''}
                  >
                    <Link
                      href={`/products/${category.slug}`}
                      className="group block overflow-hidden rounded-[var(--radius)] border border-line-light bg-surface transition-shadow hover:shadow-1"
                    >
                      <div className="relative aspect-[4/3] overflow-hidden bg-surface-variant">
                        <Image
                          src={CATEGORY_IMAGE[category.slug] ?? '/images/shop.png'}
                          alt=""
                          fill
                          sizes="(max-width: 640px) 45vw, 20vw"
                          className="object-cover transition-transform duration-500 ease-[var(--ease-out)] group-hover:scale-105"
                        />
                      </div>
                      <div className="flex items-baseline justify-between gap-2 px-3.5 py-3">
                        <span className="text-sm font-semibold text-ink group-hover:text-accent">
                          {category.label}
                        </span>
                        <span className="tnum text-xs text-muted-2">{count}</span>
                      </div>
                    </Link>
                  </li>
                );
              })}
            </ul>
          </div>
        </section>

        {/* ── New arrivals ─────────────────────────────────────────────── */}
        <section className="border-y border-line-light bg-surface py-14 lg:py-20">
          <div className="container-page">
            <SectionHeading
              eyebrow="Just landed"
              title="New arrivals"
              action={
                <Link
                  href="/products"
                  className="inline-flex h-11 items-center gap-1.5 rounded-full border border-line px-5 text-sm font-medium text-ink transition-colors hover:border-muted-2/60 hover:bg-surface-variant"
                >
                  See all <ArrowIcon className="size-3.5" />
                </Link>
              }
            />

            {products.length > 0 ? (
              <ul className="grid grid-cols-2 gap-x-4 gap-y-8 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5">
                {products.map((product) => (
                  <li key={product.id}>
                    <ProductTile product={product} />
                  </li>
                ))}
              </ul>
            ) : (
              <div className="rounded-[var(--radius)] border border-dashed border-line bg-bg px-6 py-14 text-center">
                <p className="font-display text-xl text-heading">
                  New pieces are on their way
                </p>
                <p className="mx-auto mt-2 max-w-sm text-sm text-muted">
                  Our makers are finishing the next batch. In the meantime,
                  browse the full catalogue by craft.
                </p>
                <Link
                  href="/products"
                  className="mt-5 inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover"
                >
                  Browse products
                </Link>
              </div>
            )}
          </div>
        </section>

        {/* ── Proof band ───────────────────────────────────────────────── */}
        <section className="bg-[#12211a] py-14 text-white lg:py-16 dark:bg-[#0b1712]">
          <div className="container-page grid gap-8 sm:grid-cols-3">
            {[
              ['120+', 'independent makers across Addis, Bahir Dar and Axum'],
              ['48h', 'from order to dispatch for in-stock pieces'],
              ['4.8 / 5', 'average rating across verified reviews'],
            ].map(([stat, label]) => (
              <div key={stat}>
                <p className="tnum font-display text-[40px] leading-none tracking-tight text-[#8fe0bb] sm:text-[46px]">
                  {stat}
                </p>
                <p className="mt-3 max-w-[28ch] text-sm leading-relaxed text-white/70">
                  {label}
                </p>
              </div>
            ))}
          </div>
        </section>

        {/* ── Story split ──────────────────────────────────────────────── */}
        <section className="bg-bg py-14 lg:py-20">
          <div className="container-page grid items-center gap-10 lg:grid-cols-2 lg:gap-16">
            <div className="relative order-2 aspect-[5/4] overflow-hidden rounded-[var(--radius-lg)] bg-surface-variant lg:order-1">
              <Image
                src="/images/leather.png"
                alt="Hand-stitched Ethiopian leather goods laid out on a workbench"
                fill
                sizes="(max-width: 1024px) 100vw, 560px"
                className="object-cover"
              />
            </div>
            <div className="order-1 lg:order-2">
              <SectionHeading eyebrow="Why MUDAY" title="Made once, made well" />
              <p className="text-[15px] leading-relaxed text-muted">
                Every seller is reviewed by our team before their first listing:
                workshop photos, material receipts and a sample piece. We keep
                stock numbers honest, so a dress that shows as available is a
                dress that ships.
              </p>
              <ul className="mt-6 space-y-3">
                {[
                  'Fair, agreed prices — makers set their own floor',
                  'Full refunds within 14 days, return label included',
                  'Card details never touch our servers (Stripe)',
                ].map((item) => (
                  <li key={item} className="flex gap-3 text-sm text-ink">
                    <span className="mt-1.5 size-1.5 shrink-0 rounded-full bg-accent" />
                    {item}
                  </li>
                ))}
              </ul>
              <Link
                href="/products"
                className="mt-8 inline-flex h-12 items-center gap-2 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover"
              >
                Start browsing <ArrowIcon className="size-4" />
              </Link>
            </div>
          </div>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
