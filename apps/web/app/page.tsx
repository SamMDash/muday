import Image from 'next/image';
import Link from 'next/link';
import type { Metadata } from 'next';
import { createClient } from '@/lib/supabase/server';
import { getCategoryCounts, getFeaturedProducts, productImage } from '@/lib/data/products';
import { getSellers } from '@/lib/data/sellers';
import { CATEGORIES } from '@/lib/catalogue';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { SectionHeading } from '@/components/section-heading';
import { ProductTile } from '@/components/product-tile';
import { ArrowIcon, StarIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'MUDAY — Ethiopian craft, thoughtfully found',
  description:
    'Discover Habesha clothing, chiffon, leather goods and jewellery from makers and sellers on MUDAY.',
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

  const [products, counts, sellers] = await Promise.all([
    getFeaturedProducts(8),
    getCategoryCounts(),
    getSellers(4),
  ]);

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main">
        <div aria-hidden="true" className="tibeb-border h-2 opacity-80" />

        {/* Editorial hero */}
        <section className="relative overflow-hidden border-b border-line-light bg-bg">
          <div className="container-page grid items-center gap-9 py-12 sm:py-16 lg:grid-cols-[0.92fr_1.08fr] lg:gap-16 lg:py-20">
            <div className="relative z-10">
              <p className="mb-5 inline-flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">
                <span className="h-px w-7 bg-accent" />
                The art of Ethiopian making
              </p>
              <h1 className="max-w-[12ch] font-display text-[42px] leading-[0.99] tracking-[-0.045em] text-heading sm:text-[56px] lg:text-[68px]">
                Heritage, woven into <span className="text-accent">today.</span>
              </h1>
              <p className="mt-6 max-w-[43ch] text-[15px] leading-[1.85] text-muted sm:text-base">
                Explore Habesha clothing, flowing chiffon, leather pieces and
                jewellery. Discover the details, textures and people behind
                every find.
              </p>
              <div className="mt-8 flex flex-wrap items-center gap-3">
                <Link
                  href="/products"
                  className="group inline-flex h-12 items-center gap-3 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent transition-all hover:-translate-y-0.5 hover:bg-accent-hover"
                >
                  Explore the collection
                  <ArrowIcon className="size-4 transition-transform duration-200 group-hover:translate-x-1" />
                </Link>
                <Link
                  href="/products/habesha-dress"
                  className="inline-flex h-12 items-center rounded-full border border-line bg-surface/70 px-6 text-sm font-semibold text-ink transition-colors hover:border-accent/60 hover:bg-surface"
                >
                  Discover Habesha
                </Link>
              </div>
              <div className="mt-9 flex items-center gap-3">
                <span className="h-px w-10 bg-accent/70" />
                <p className="text-[10px] font-semibold uppercase tracking-[0.19em] text-muted-2">
                  Rooted in craft · Made to be worn
                </p>
              </div>
            </div>

            <div className="relative mx-auto w-full max-w-[680px] lg:ml-auto">
              <div className="absolute -inset-3 rounded-[28px] border border-accent/20 sm:-inset-4" />
              <div className="relative aspect-[5/4] overflow-hidden rounded-[22px] bg-surface-variant shadow-2 sm:aspect-[6/5]">
                <Image
                  src="/images/kemis.png"
                  alt="Habesha clothing featuring traditional woven and embroidered detailing"
                  fill
                  priority
                  sizes="(max-width: 1024px) 100vw, 650px"
                  className="object-cover"
                />
                <div className="absolute inset-0 bg-gradient-to-t from-[#20170f]/45 via-transparent to-transparent" />
                <div className="absolute bottom-5 left-5 right-5 flex items-end justify-between gap-4 sm:bottom-7 sm:left-7 sm:right-7">
                  <div>
                    <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-white/75">
                      A language of detail
                    </p>
                    <p className="mt-1 font-display text-2xl text-white sm:text-3xl">
                      The Habesha edit
                    </p>
                  </div>
                  <span className="grid size-11 shrink-0 place-items-center rounded-full border border-white/45 bg-white/10 text-white backdrop-blur-sm">
                    <ArrowIcon className="size-4" />
                  </span>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* Discover by craft */}
        <section className="bg-bg py-14 sm:py-16 lg:py-20">
          <div className="container-page">
            <SectionHeading
              eyebrow="Explore the details"
              title="Find your kind of craft"
              action={
                <Link
                  href="/products"
                  className="inline-flex items-center gap-2 text-sm font-semibold text-accent transition-colors hover:text-accent-hover"
                >
                  View all <ArrowIcon className="size-3.5" />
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
                      className="group block"
                    >
                      <div className="relative aspect-[4/5] overflow-hidden rounded-[var(--radius)] bg-surface-variant">
                        <Image
                          src={CATEGORY_IMAGE[category.slug] ?? '/images/shop.png'}
                          alt={category.label}
                          fill
                          sizes="(max-width: 640px) 46vw, 20vw"
                          className="object-cover transition-transform duration-700 ease-[var(--ease-out)] group-hover:scale-[1.045]"
                        />
                        <div className="absolute inset-0 bg-gradient-to-t from-[#1b130d]/75 via-transparent to-transparent" />
                        <div className="absolute inset-x-0 bottom-0 flex items-end justify-between gap-2 p-3.5 sm:p-4">
                          <div>
                            <p className="font-display text-lg text-white sm:text-xl">
                              {category.label}
                            </p>
                            <p className="mt-0.5 text-[10px] uppercase tracking-[0.13em] text-white/70">
                              {count} {count === 1 ? 'piece' : 'pieces'}
                            </p>
                          </div>
                          <span className="mb-0.5 grid size-8 shrink-0 place-items-center rounded-full border border-white/45 text-white transition-all group-hover:bg-white group-hover:text-[#2b211a]">
                            <ArrowIcon className="size-3.5" />
                          </span>
                        </div>
                      </div>
                    </Link>
                  </li>
                );
              })}
            </ul>
          </div>
        </section>

        {/* Direct route into newest products — the entire feature is a link. */}
        <section className="bg-bg pb-12 sm:pb-16">
          <div className="container-page">
            <Link href="/products?sort=newest"
              className="group relative grid min-h-[220px] overflow-hidden rounded-[var(--radius-lg)] bg-[#241b16] sm:min-h-[250px] lg:grid-cols-[1.05fr_0.95fr]">
              {products[0] && productImage(products[0]) && (
                <div className="absolute inset-0 lg:inset-y-0 lg:left-[42%] lg:right-0">
                  <Image src={productImage(products[0])!} alt={products[0].name} fill
                    sizes="(max-width: 1024px) 100vw, 55vw"
                    className="object-cover opacity-65 transition-transform duration-700 group-hover:scale-[1.035]" />
                </div>
              )}
              <div className="relative z-10 flex flex-col items-start justify-center p-6 sm:p-9 lg:col-start-1 lg:row-start-1 lg:bg-gradient-to-r lg:from-[#241b16] lg:via-[#241b16] lg:to-transparent">
                <span className="text-[10px] font-semibold uppercase tracking-[0.2em] text-[#e5bd79]">Fresh from the marketplace</span>
                <h2 className="mt-3 max-w-[15ch] font-display text-3xl leading-[1.08] text-white sm:text-4xl">New finds, worth discovering.</h2>
                <span className="mt-5 inline-flex h-10 items-center gap-2 rounded-full bg-[#e5bd79] px-5 text-xs font-semibold text-[#241b16]">
                  Explore new arrivals <ArrowIcon className="size-3.5 transition-transform group-hover:translate-x-1" />
                </span>
              </div>
            </Link>
          </div>
        </section>

        {/* Product discovery */}
        <section className="border-y border-line-light bg-surface py-14 sm:py-16 lg:py-20">
          <div className="container-page">
            <SectionHeading
              eyebrow="Selected for discovery"
              title="Shop the Latest"
            />
            {products.length > 0 ? (
              <ul className="grid grid-cols-2 gap-x-4 gap-y-8 sm:grid-cols-3 lg:grid-cols-4 lg:gap-x-5">
                {products.map((product) => (
                  <li key={product.id}>
                    <ProductTile product={product} tall />
                  </li>
                ))}
              </ul>
            ) : (
              <div className="rounded-[var(--radius-lg)] border border-dashed border-line bg-bg px-6 py-14 text-center">
                <p className="font-display text-2xl text-heading">
                  The next finds are taking shape
                </p>
                <p className="mx-auto mt-2 max-w-sm text-sm leading-relaxed text-muted">
                  Browse the catalogue to explore the pieces currently
                  available.
                </p>
                <Link
                  href="/products"
                  className="mt-5 inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover"
                >
                  Browse the catalogue
                </Link>
              </div>
            )}
            <div className="mt-9 flex justify-center">
              <Link
                href="/shop-the-latest"
                className="inline-flex h-11 items-center gap-2 rounded-full border border-line px-6 text-sm font-semibold text-ink transition-colors hover:border-accent/60 hover:bg-surface-variant"
              >
                View all <ArrowIcon className="size-3.5" />
              </Link>
            </div>
          </div>
        </section>

        {/* Live seller discovery: real approved shops, not a generic promotional banner. */}
        <section className="bg-surface py-12 sm:py-16">
          <div className="container-page">
            <div className="mb-7 flex items-end justify-between gap-4">
              <div>
                <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">
                  Meet the people behind the pieces
                </p>
                <h2 className="mt-2 font-display text-3xl leading-tight text-heading sm:text-4xl">
                  Shop by maker
                </h2>
                <p className="mt-2 max-w-xl text-sm leading-6 text-muted">
                  Discover independent Ethiopian shops and explore the collections they bring to MUDAY.
                </p>
              </div>
              <Link
                href="/sellers"
                className="inline-flex h-10 shrink-0 items-center gap-2 rounded-full border border-line px-4 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent sm:px-5 sm:text-sm"
              >
                All shops <ArrowIcon className="size-3.5" />
              </Link>
            </div>

            {sellers.length > 0 ? (
              <ul className="grid grid-cols-2 gap-3 sm:grid-cols-2 sm:gap-4 lg:grid-cols-4">
                {sellers.map((seller) => (
                  <li key={seller.id}>
                    <Link
                      href={`/sellers/${seller.id}`}
                      className="group flex h-full flex-col overflow-hidden rounded-[var(--radius)] border border-line bg-bg transition-all duration-300 hover:-translate-y-1 hover:border-accent/50 hover:shadow-2"
                    >
                      <div className="relative flex aspect-[1.35/1] items-center justify-center overflow-hidden bg-accent-soft">
                        {seller.logo_url ? (
                          <Image
                            src={seller.logo_url}
                            alt={`${seller.shop_name} shop logo`}
                            fill
                            sizes="(max-width: 640px) 46vw, 24vw"
                            className="object-cover transition-transform duration-500 group-hover:scale-[1.04]"
                          />
                        ) : (
                          <span className="font-display text-5xl text-accent/70">
                            {seller.shop_name.charAt(0).toUpperCase()}
                          </span>
                        )}
                        {seller.photo_url && (
                          <span className="absolute bottom-3 left-3 size-10 overflow-hidden rounded-full border-2 border-white/90 bg-bg shadow-md">
                            <Image
                              src={seller.photo_url}
                              alt={`${seller.name} profile`}
                              fill
                              sizes="40px"
                              className="object-cover"
                            />
                          </span>
                        )}
                        {seller.is_verified && (
                          <span className="absolute right-3 top-3 rounded-full bg-bg/95 px-2.5 py-1 text-[9px] font-bold uppercase tracking-wider text-accent shadow-sm">
                            Verified
                          </span>
                        )}
                      </div>
                      <div className="flex flex-1 flex-col p-3.5 sm:p-4">
                        <h3 className="line-clamp-1 text-sm font-semibold text-heading transition-colors group-hover:text-accent sm:text-[15px]">
                          {seller.shop_name}
                        </h3>
                        {seller.name && seller.name !== seller.shop_name && (
                          <p className="mt-1 line-clamp-1 text-[11px] text-muted">
                            by {seller.name}
                          </p>
                        )}
                        {seller.specialties && seller.specialties.length > 0 && (
                          <p className="mt-2 line-clamp-1 text-[11px] text-muted">
                            {seller.specialties.slice(0, 2).join(' · ')}
                          </p>
                        )}
                        <div className="mt-auto flex items-center justify-between gap-2 pt-3">
                          {seller.rating && seller.rating > 0 ? (
                            <span className="inline-flex items-center gap-1 text-xs font-medium text-ink">
                              <StarIcon className="size-3.5 text-gold" />
                              {Number(seller.rating).toFixed(1)}
                            </span>
                          ) : (
                            <span className="text-[10px] text-muted">Discover this shop</span>
                          )}
                          <span className="text-[11px] font-semibold text-accent">
                            Visit shop <span aria-hidden="true">→</span>
                          </span>
                        </div>
                      </div>
                    </Link>
                  </li>
                ))}
              </ul>
            ) : (
              <div className="rounded-[var(--radius)] border border-dashed border-line bg-bg px-6 py-10 text-center">
                <p className="font-display text-xl text-heading">New shops are joining the marketplace</p>
                <p className="mt-2 text-sm text-muted">Explore the seller directory to discover available shops.</p>
                <Link href="/sellers" className="mt-4 inline-flex h-10 items-center rounded-full bg-accent px-5 text-xs font-semibold text-on-accent">
                  Explore all shops
                </Link>
              </div>
            )}
          </div>
        </section>

        {/* Brand story — no unsupported operational or review claims */}
        <section className="bg-bg py-14 sm:py-16 lg:py-20">
          <div className="container-page grid items-center gap-9 lg:grid-cols-[1fr_0.95fr] lg:gap-16">
            <div className="relative order-2 aspect-[5/4] overflow-hidden rounded-[var(--radius-lg)] bg-surface-variant lg:order-1">
              <Image
                src="/images/leather.png"
                alt="Leather goods and material details"
                fill
                sizes="(max-width: 1024px) 100vw, 560px"
                className="object-cover"
              />
              <div className="absolute inset-x-0 bottom-0 h-1.5 tibeb-border opacity-90" />
            </div>
            <div className="order-1 lg:order-2">
              <p className="mb-4 text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">
                More than a marketplace
              </p>
              <h2 className="max-w-[13ch] font-display text-3xl leading-[1.08] tracking-tight text-heading sm:text-4xl">
                A place for craft to find its people.
              </h2>
              <p className="mt-5 max-w-[48ch] text-[15px] leading-[1.85] text-muted">
                MUDAY brings a considered selection of Ethiopian fashion and
                lifestyle pieces into one place. Move between familiar
                traditions and contemporary interpretations, and find pieces
                that feel distinctly yours.
              </p>
              <Link
                href="/about"
                className="mt-8 inline-flex h-12 items-center gap-2 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover"
              >
                Our story <ArrowIcon className="size-4" />
              </Link>
            </div>
          </div>
        </section>
        <div aria-hidden="true" className="tibeb-border h-2 opacity-80" />
      </main>
      <SiteFooter />
    </>
  );
}
