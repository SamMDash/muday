import type { Metadata } from 'next';
import Link from 'next/link';
import { CATEGORIES } from '@/lib/catalogue';
import { getProducts } from '@/lib/data/products';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ProductTile } from '@/components/product-tile';
import { SearchBar } from '@/components/search-bar';
import { CatalogueFilters } from '@/components/catalogue-toolbar';

export const metadata: Metadata = {
  title: 'Search',
  description: 'Discover Ethiopian-inspired clothing, accessories and home pieces across the MUDAY marketplace.',
  robots: { index: false, follow: true },
};

type Search = Promise<{ q?: string; sort?: string; inStock?: string; page?: string; minPrice?: string; maxPrice?: string }>;

export default async function SearchPage({ searchParams }: { searchParams: Search }) {
  const { q, sort: sortParam, inStock, page: pageParam, minPrice: minParam, maxPrice: maxParam } = await searchParams;
  const term = (q ?? '').trim();
  const page = Math.max(1, Number(pageParam) || 1);
  const sort =
    sortParam === 'price-asc' || sortParam === 'price-desc' || sortParam === 'rating'
      ? sortParam
      : 'newest';
  const minPrice = Number(minParam) > 0 ? Number(minParam) : null;
  const maxPrice = Number(maxParam) > 0 ? Number(maxParam) : null;

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  const { items, total } = term
    ? await getProducts({ query: term, page, sort, inStock: inStock === '1', minPrice, maxPrice })
    : { items: [], total: 0 };

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main">
        <div aria-hidden="true" className="site-tibeb-rule" />
        <div className="border-b border-line-light bg-surface">
          <div className="container-page py-9 lg:py-14">
            <p className="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
              Search MUDAY
            </p>
            <h1 className="mt-3 max-w-3xl font-display text-[32px] leading-[1.08] tracking-tight text-heading sm:text-[44px] lg:text-[48px]">
              {term ? `Results for “${term}”` : 'Find your next piece'}
            </h1>
            <div className="mt-6 max-w-2xl">
              <SearchBar variant="page" initialTerm={term} autoFocus={!term} />
            </div>
            <div className="mt-5 flex flex-wrap items-center gap-2">
              <span className="text-xs text-muted-2">Popular:</span>
              {CATEGORIES.slice(0, 5).map((category) => (
                <Link
                  key={category.slug}
                  href={`/products/${category.slug}`}
                  className="rounded-full border border-line bg-bg px-3 py-1.5 text-xs font-medium text-ink transition-colors hover:border-accent hover:text-accent"
                >
                  {category.label}
                </Link>
              ))}
            </div>
          </div>
        </div>

        <div className="container-page py-9 lg:py-12">
          {!term ? (
            <div className="rounded-[var(--radius-lg)] border border-line-light bg-surface px-6 py-16 text-center shadow-[var(--shadow-1)]">
              <p className="font-display text-2xl text-heading">Start with a craft</p>
              <p className="mx-auto mt-2 max-w-md text-sm text-muted">
                Type a name, a craft or a colour. Suggestions appear as you type, so you can
                jump straight to a piece.
              </p>
              <Link
                href="/products"
                className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover"
              >
                Browse everything
              </Link>
            </div>
          ) : (
            <>
              <div className="mb-6 flex flex-wrap items-center justify-between gap-4 border-b border-line-light pb-4">
                <p className="tnum text-sm text-muted">
                  {total} {total === 1 ? 'piece' : 'pieces'} found
                </p>
                <CatalogueFilters />
              </div>
              {items.length > 0 ? (
                <ul className="grid grid-cols-2 gap-x-4 gap-y-8 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5">
                  {items.map((product) => (
                    <li key={product.id}>
                      <ProductTile product={product} />
                    </li>
                  ))}
                </ul>
              ) : (
                <div className="rounded-[var(--radius)] border border-dashed border-line bg-surface px-6 py-16 text-center">
                  <p className="font-display text-2xl text-heading">No matches yet</p>
                  <p className="mx-auto mt-2 max-w-sm text-sm text-muted">
                    Nothing in the market matches “{term}”. Try a broader word, or browse a
                    craft instead.
                  </p>
                  <Link
                    href="/products"
                    className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover"
                  >
                    Browse all pieces
                  </Link>
                </div>
              )}
              {total > 24 && (
                <nav aria-label="Pagination" className="mt-12 flex justify-center gap-2">
                  {Array.from({ length: Math.ceil(total / 24) }).map((_, index) => {
                    const number = index + 1;
                    const params = new URLSearchParams({ q: term, page: String(number) });
                    if (sort !== 'newest') params.set('sort', sort);
                    if (inStock === '1') params.set('inStock', '1');
                    if (minPrice) params.set('minPrice', String(minPrice));
                    if (maxPrice) params.set('maxPrice', String(maxPrice));
                    return (
                      <Link
                        key={number}
                        href={`/search?${params.toString()}`}
                        aria-current={number === page ? 'page' : undefined}
                        className={`tnum grid size-11 place-items-center rounded-full border text-sm ${
                          number === page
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
            </>
          )}
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
