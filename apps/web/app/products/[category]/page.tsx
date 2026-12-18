import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { CATEGORIES, categoryCodeFromSlug } from '@/lib/catalogue';
import { getProducts } from '@/lib/data/products';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ProductTile } from '@/components/product-tile';
import { CatalogueFilters } from '@/components/catalogue-toolbar';

type Params = Promise<{ category: string }>;
type Search = Promise<{
  page?: string;
  q?: string;
  sort?: string;
  inStock?: string;
  minPrice?: string;
  maxPrice?: string;
}>;

export const revalidate = 120;

function resolveCategory(slug: string) {
  return CATEGORIES.find((c) => c.slug === slug) ?? null;
}

export async function generateMetadata({
  params,
}: {
  params: Params;
}): Promise<Metadata> {
  const { category } = await params;
  const match = resolveCategory(category);
  const title = match ? match.label : 'All products';
  return {
    title,
    description: `Discover ${title.toLowerCase()} on MUDAY.`,
  };
}

export default async function CategoryPage({
  params,
  searchParams,
}: {
  params: Params;
  searchParams: Search;
}) {
  const { category } = await params;
  const {
    page: pageParam,
    sort: sortParam,
    inStock,
    minPrice: minParam,
    maxPrice: maxParam,
  } = await searchParams;
  const match = resolveCategory(category);
  if (!match) notFound();

  const page = Math.max(1, Number(pageParam) || 1);
  const minPrice = Number(minParam) > 0 ? Number(minParam) : null;
  const maxPrice = Number(maxParam) > 0 ? Number(maxParam) : null;
  const sort =
    sortParam === 'price-asc' || sortParam === 'price-desc' || sortParam === 'rating'
      ? sortParam
      : 'newest';
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  const { items, total } = await getProducts({
    categoryCode: categoryCodeFromSlug(category),
    page,
    sort,
    inStock: inStock === '1',
    minPrice,
    maxPrice,
  });
  const pages = Math.max(1, Math.ceil(total / 24));
  const pageQuery = (number: number) => {
    const params = new URLSearchParams({ page: String(number) });
    if (sort !== 'newest') params.set('sort', sort);
    if (inStock === '1') params.set('inStock', '1');
    if (minPrice) params.set('minPrice', String(minPrice));
    if (maxPrice) params.set('maxPrice', String(maxPrice));
    return `/products/${category}?${params.toString()}`;
  };

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main">
        <div aria-hidden="true" className="tibeb-border h-1.5 opacity-75" />
        <div className="catalogue-hero relative overflow-hidden border-b border-line-light bg-surface">
          <div className="container-page relative py-12 sm:py-14 lg:py-16">
            <nav aria-label="Breadcrumb" className="mb-4 text-xs text-muted-2">
              <Link href="/" className="hover:text-accent">Home</Link>
              <span className="mx-2">/</span>
              <span className="text-ink">{match.label}</span>
            </nav>
            <p className="mb-3 text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">Browse by craft</p>
            <h1 className="max-w-3xl font-display text-[38px] leading-[1.04] tracking-[-0.035em] text-heading sm:text-[48px]">
              {match.label}
            </h1>
            <p className="tnum mt-3 text-sm text-muted">
              {total} {total === 1 ? 'piece' : 'pieces'} in this collection
            </p>
          </div>
          <nav aria-label="Explore other crafts" className="container-page flex flex-wrap gap-2 pb-7">
            {CATEGORIES.filter((category) => category.slug !== match.slug).map((category) => (
              <Link key={category.slug} href={`/products/${category.slug}`} className="inline-flex h-9 items-center rounded-full border border-line bg-bg/70 px-4 text-xs font-medium text-ink transition-all hover:-translate-y-0.5 hover:border-accent hover:bg-surface hover:text-accent">
                {category.label}
              </Link>
            ))}
          </nav>
        </div>

        <div className="container-page py-10 sm:py-12 lg:py-16">
          <div className="catalogue-toolbar mb-7 border-b border-line-light pb-5">
            <CatalogueFilters />
          </div>
          {items.length > 0 ? (
            <ul className="grid grid-cols-2 gap-x-3 gap-y-8 sm:gap-x-4 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5 lg:gap-y-10">
              {items.map((product) => (
                <li key={product.id}>
                  <ProductTile product={product} />
                </li>
              ))}
            </ul>
          ) : (
            <div className="rounded-[var(--radius)] border border-dashed border-line bg-surface px-6 py-16 text-center">
              <p className="font-display text-2xl text-heading">
                Nothing here yet
              </p>
              <p className="mx-auto mt-2 max-w-sm text-sm text-muted">
                Our makers are restocking this craft. Browse everything else in
                the meantime.
              </p>
              <Link
                href="/products"
                className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover"
              >
                All products
              </Link>
            </div>
          )}

          {pages > 1 && (
            <nav aria-label="Pagination" className="mt-12 flex items-center justify-center gap-2">
              {Array.from({ length: pages }).map((_, index) => {
                const number = index + 1;
                const active = number === page;
                return (
                  <Link
                    key={number}
                    href={pageQuery(number)}
                    aria-current={active ? 'page' : undefined}
                    className={`tnum grid size-11 place-items-center rounded-full border text-sm transition-colors ${
                      active
                        ? 'border-accent bg-accent text-on-accent'
                        : 'border-line bg-surface text-ink hover:border-muted-2/60'
                    }`}
                  >
                    {number}
                  </Link>
                );
              })}
            </nav>
          )}
        </div>
        <div aria-hidden="true" className="tibeb-border mt-16 h-1.5 opacity-65" />
      </main>
      <SiteFooter />
    </>
  );
}
