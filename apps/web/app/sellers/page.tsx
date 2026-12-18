import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { getSellers } from '@/lib/data/sellers';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { getViewer } from '@/lib/auth';
import { StarIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'Discover shops',
  description: 'Explore independent shops and the people behind their collections on MUDAY.',
};

export default async function SellersPage({
  searchParams,
}: {
  searchParams: Promise<{ shop?: string; q?: string; category?: string; verified?: string; sort?: string }>;
}) {
  const { shop, q = '', category = '', verified = '', sort = 'rating' } = await searchParams;
  if (shop) redirect(`/sellers/${shop}`);

  const [user, allSellers] = await Promise.all([getViewer(), getSellers(100)]);
  const categories = [...new Set(allSellers.map((seller) => seller.business_category).filter((value): value is string => Boolean(value?.trim())))].sort((a, b) => a.localeCompare(b));
  const query = q.trim().toLocaleLowerCase();
  const filtered = allSellers.filter((seller) => {
    const matchesQuery = !query || [
      seller.shop_name, seller.name, seller.business_description ?? '',
      ...(seller.specialties ?? []), seller.business_category ?? '',
    ].some((value) => value.toLocaleLowerCase().includes(query));
    const matchesCategory = !category || seller.business_category === category;
    const matchesVerified = verified !== 'true' || seller.is_verified === true;
    return matchesQuery && matchesCategory && matchesVerified;
  });
  const sorted = [...filtered].sort((a, b) => {
    if (sort === 'name') return a.shop_name.localeCompare(b.shop_name);
    if (sort === 'newest') return (b.established_year ?? 0) - (a.established_year ?? 0);
    if (sort === 'sales') return (b.total_sales ?? 0) - (a.total_sales ?? 0);
    return (b.rating ?? 0) - (a.rating ?? 0);
  });
  const hasFilters = Boolean(query || category || verified === 'true');
  const featured = !hasFilters && sort === 'rating' ? sorted[0] : undefined;
  const visibleSellers = featured ? sorted.slice(1) : sorted;

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="mb-4 h-px w-20 bg-[var(--color-accent)]" aria-hidden="true" />
        <p className="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">The MUDAY marketplace</p>
        <h1 className="mt-3 max-w-2xl font-display text-[34px] leading-[1.08] tracking-tight text-heading sm:text-[48px]">Discover the shops behind the craft.</h1>
        <p className="mt-4 max-w-xl text-[15px] leading-7 text-muted">Explore independent storefronts, learn about each shop and browse the pieces in its collection.</p>

        {featured && (
          <Link
            href={`/sellers/${featured.id}`}
            className="group mt-9 grid gap-6 rounded-[var(--radius)] border border-line bg-surface p-6 transition-colors hover:border-ink/30 sm:grid-cols-[auto_1fr_auto] sm:items-center lg:p-8"
          >
            <span className="relative size-20 shrink-0 overflow-hidden rounded-full bg-accent-soft">
              {featured.logo_url ? (
                <Image src={featured.logo_url} alt={featured.shop_name} fill sizes="80px" className="object-cover" />
              ) : (
                <span className="grid h-full place-items-center font-display text-2xl text-accent">
                  {featured.shop_name.charAt(0).toUpperCase()}
                </span>
              )}
            </span>
            <span>
              <span className="text-[11px] font-semibold uppercase tracking-[0.16em] text-accent">
                Maker spotlight
              </span>
              <span className="mt-1 block font-display text-2xl leading-tight text-heading group-hover:text-accent">
                {featured.shop_name}
              </span>
              <span className="mt-1.5 flex items-center gap-1.5 text-xs text-muted">
                {featured.rating ? (
                  <>
                    <StarIcon className="size-3 text-gold" />
                    <span className="tnum">{Number(featured.rating).toFixed(1)}</span>
                    <span>·</span>
                  </>
                ) : null}
                {featured.specialties?.[0] ? <span>· {featured.specialties[0]}</span> : null}
              </span>
            </span>
            <span className="inline-flex h-11 items-center rounded-full border border-line bg-surface-variant px-5 text-sm font-semibold text-heading transition-colors group-hover:border-accent group-hover:text-accent">
              Explore shop <span aria-hidden="true" className="ml-2">→</span>
            </span>
          </Link>
        )}

        <form action="/sellers" method="get" className="mt-8 grid gap-3 rounded-[var(--radius)] border border-line bg-surface p-4 sm:grid-cols-[minmax(0,1fr)_minmax(150px,0.7fr)_minmax(130px,0.55fr)_auto] sm:items-end">
          <label className="block">
            <span className="mb-1.5 block text-[11px] font-semibold text-muted">Search shops</span>
            <input name="q" defaultValue={q} placeholder="Shop, maker or specialty" className="h-11 w-full rounded-full border border-line bg-bg px-4 text-sm text-ink outline-none transition focus:border-accent" />
          </label>
          <label className="block">
            <span className="mb-1.5 block text-[11px] font-semibold text-muted">Category</span>
            <select name="category" defaultValue={category} className="h-11 w-full rounded-full border border-line bg-bg px-4 text-sm text-ink outline-none focus:border-accent">
              <option value="">All categories</option>
              {categories.map((item) => <option key={item} value={item}>{item}</option>)}
            </select>
          </label>
          <label className="block">
            <span className="mb-1.5 block text-[11px] font-semibold text-muted">Sort by</span>
            <select name="sort" defaultValue={sort} className="h-11 w-full rounded-full border border-line bg-bg px-4 text-sm text-ink outline-none focus:border-accent">
              <option value="rating">Top rated</option>
              <option value="sales">Best selling</option>
              <option value="name">Shop name</option>
              <option value="newest">Established recently</option>
            </select>
          </label>
          <div className="flex h-11 items-center gap-2">
            <input type="checkbox" id="verified" name="verified" value="true" defaultChecked={verified === 'true'} className="size-4 accent-[var(--color-accent)]" />
            <label htmlFor="verified" className="whitespace-nowrap text-xs font-medium text-heading">Verified only</label>
            <button type="submit" className="ml-auto inline-flex h-10 items-center rounded-full bg-accent px-4 text-xs font-semibold text-on-accent hover:bg-accent-hover">Apply</button>
          </div>
        </form>

        <div className="mt-6 flex items-center justify-between gap-3">
          <p className="text-sm text-muted"><span className="font-semibold text-heading">{filtered.length}</span> {filtered.length === 1 ? 'shop' : 'shops'} found</p>
          {hasFilters && <Link href="/sellers" className="text-xs font-semibold text-accent hover:underline">Clear filters</Link>}
        </div>

        {allSellers.length === 0 ? (
          <div className="mt-10 rounded-[var(--radius)] border border-dashed border-line p-10 text-center">
            <p className="text-sm text-muted">
              No shops are listed yet. If you make Ethiopian goods,{' '}
              <Link href="/seller" className="font-semibold text-accent hover:underline">
                apply to sell on MUDAY
              </Link>
              .
            </p>
          </div>
        ) : visibleSellers.length === 0 ? (
          <div className="mt-8 rounded-[var(--radius)] border border-dashed border-line p-10 text-center">
            <p className="font-display text-xl text-heading">No shops match those filters</p>
            <p className="mt-2 text-sm text-muted">Try another name or category, or clear the filters.</p>
            <Link href="/sellers" className="mt-4 inline-flex h-10 items-center rounded-full bg-accent px-5 text-xs font-semibold text-on-accent">Show all shops</Link>
          </div>
        ) : (
          <ul className="mt-5 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {visibleSellers.map((seller) => (
              <li key={seller.id}>
                <Link
                  href={`/sellers/${seller.id}`}
                  className="group flex h-full flex-col rounded-[var(--radius)] border border-line bg-surface p-6 transition-colors hover:border-ink/30"
                >
                  <div className="flex items-center gap-4">
                    <span className="relative size-14 shrink-0 overflow-hidden rounded-full bg-accent-soft">
                      {seller.logo_url ? (
                        <Image
                          src={seller.logo_url}
                          alt={seller.shop_name}
                          fill
                          sizes="56px"
                          className="object-cover"
                        />
                      ) : (
                        <span className="grid h-full place-items-center font-display text-xl text-accent">
                          {seller.shop_name.charAt(0).toUpperCase()}
                        </span>
                      )}
                    </span>
                    <div className="min-w-0">
                      <h2 className="truncate text-[15px] font-semibold text-heading group-hover:text-accent">
                        {seller.shop_name}
                      </h2>
                      {seller.name && seller.name !== seller.shop_name && (
                        <p className="mt-0.5 truncate text-[11px] text-muted">by {seller.name}</p>
                      )}
                      {seller.is_verified && (
                        <span className="mt-1 inline-flex rounded-full bg-accent-soft px-2 py-0.5 text-[9px] font-bold uppercase tracking-wider text-accent">Verified</span>
                      )}
                      <p className="mt-1 flex items-center gap-1.5 text-xs text-muted">
                        {seller.rating ? (
                          <>
                            <StarIcon className="size-3 text-gold" />
                            <span className="tnum">{Number(seller.rating).toFixed(1)}</span>
                            <span>·</span>
                          </>
                        ) : null}

                      </p>
                    </div>
                  </div>

                  {seller.business_description && (
                    <p className="mt-4 line-clamp-3 text-sm leading-relaxed text-muted">
                      {seller.business_description}
                    </p>
                  )}

                  <div className="mt-auto flex flex-wrap gap-1.5 pt-4">
                    {(seller.specialties ?? []).slice(0, 3).map((specialty) => (
                      <span
                        key={specialty}
                        className="rounded-full bg-surface-variant px-2.5 py-1 text-[11px] font-medium text-muted"
                      >
                        {specialty}
                      </span>
                    ))}
                  </div>
                </Link>
              </li>
            ))}
          </ul>
        )}

        <div className="mt-12 rounded-[var(--radius)] bg-accent-soft p-8 text-center">
          <h2 className="font-display text-2xl text-heading">Make something worth selling?</h2>
          <p className="mx-auto mt-2 max-w-md text-sm text-muted">
            Share your work with shoppers and manage your own storefront on MUDAY.
          </p>
          <Link
            href="/seller"
            className="mt-5 inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
          >
            Become a seller
          </Link>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
