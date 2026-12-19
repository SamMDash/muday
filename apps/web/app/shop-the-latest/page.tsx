import type { Metadata } from 'next';
import Link from 'next/link';
import { getProducts } from '@/lib/data/products';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ProductTile } from '@/components/product-tile';

type Search = Promise<{ page?: string }>;

export const metadata: Metadata = {
  title: 'Shop the Latest | MUDAY',
  description: 'Explore the latest Ethiopian fashion and lifestyle pieces on MUDAY.',
};

export const revalidate = 120;

export default async function ShopTheLatestPage({ searchParams }: { searchParams: Search }) {
  const { page: pageParam } = await searchParams;
  const page = Math.max(1, Number(pageParam) || 1);
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  const { items, total } = await getProducts({ page, sort: 'newest' });
  const pages = Math.max(1, Math.ceil(total / 24));

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main">
        <div aria-hidden="true" className="tibeb-border h-1.5 opacity-75" />
        <header className="border-b border-line-light bg-surface">
          <div className="container-page py-10 sm:py-14">
            <nav aria-label="Breadcrumb" className="mb-4 text-xs text-muted-2">
              <Link href="/" className="hover:text-accent">Home</Link>
              <span className="mx-2">/</span>
              <span className="text-ink">Shop the Latest</span>
            </nav>
            <p className="mb-3 text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">Fresh from the marketplace</p>
            <h1 className="font-display text-[38px] leading-[1.04] tracking-[-0.035em] text-heading sm:text-[48px]">Shop the Latest</h1>
            <p className="mt-3 text-sm text-muted">{total} {total === 1 ? 'piece' : 'pieces'} to discover</p>
          </div>
        </header>
        <div className="container-page py-9 sm:py-12">
          {items.length ? (
            <ul className="grid grid-cols-2 gap-x-3 gap-y-8 sm:gap-x-4 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5 lg:gap-y-10">
              {items.map((product) => (
                <li key={product.id}>
                  <ProductTile product={product} tall />
                </li>
              ))}
            </ul>
          ) : (
            <div className="rounded-[var(--radius-lg)] border border-dashed border-line bg-surface px-6 py-16 text-center">
              <p className="font-display text-2xl text-heading">New finds are on their way</p>
              <p className="mt-2 text-sm text-muted">Please check back soon for the latest pieces.</p>
            </div>
          )}
          {pages > 1 && (
            <nav aria-label="Pagination" className="mt-12 flex items-center justify-center gap-2">
              {Array.from({ length: pages }).map((_, index) => {
                const number = index + 1;
                return (
                  <Link
                    key={number}
                    href={number === 1 ? '/shop-the-latest' : `/shop-the-latest?page=${number}`}
                    aria-current={number === page ? 'page' : undefined}
                    className={`tnum grid size-11 place-items-center rounded-full border text-sm transition-colors ${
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
        </div>
        <div aria-hidden="true" className="tibeb-border mt-10 h-1.5 opacity-65" />
      </main>
      <SiteFooter />
    </>
  );
}
