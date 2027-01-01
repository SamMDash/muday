import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { getSeller, getSellerProducts } from '@/lib/data/sellers';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ProductTile } from '@/components/product-tile';
import { getViewer } from '@/lib/auth';
import { StarIcon } from '@/components/icons';

export async function generateMetadata({
  params,
}: {
  params: Promise<{ id: string }>;
}): Promise<Metadata> {
  const { id } = await params;
  const seller = await getSeller(id);
  if (!seller) return { title: 'Shop not found' };
  return {
    title: seller.shop_name,
    description:
      seller.business_description ??
      `${seller.shop_name} on MUDAY. Explore the shop profile and available products.`,
  };
}

export default async function SellerPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<{ q?: string; category?: string; sort?: string }> }) {
  const { id } = await params;
  const { q = '', category = '', sort = 'newest' } = await searchParams;
  const [user, seller] = await Promise.all([getViewer(), getSeller(id)]);
  if (!seller) notFound();

  const allProducts = await getSellerProducts(seller.id);
  const categories = [...new Set(allProducts.map((product) => product.category).filter((value): value is string => Boolean(value?.trim())))].sort((a, b) => a.localeCompare(b));
  const query = q.trim().toLocaleLowerCase();
  const filteredProducts = allProducts.filter((product) => {
    const matchesQuery = !query || [product.name, product.category ?? '', product.brand ?? ''].some((value) => value.toLocaleLowerCase().includes(query));
    return matchesQuery && (!category || product.category === category);
  });
  const products = [...filteredProducts].sort((a, b) => {
    if (sort === 'price-low') return a.price - b.price;
    if (sort === 'price-high') return b.price - a.price;
    if (sort === 'rating') return (b.rating ?? 0) - (a.rating ?? 0);
    return (b.created_at ?? '').localeCompare(a.created_at ?? '');
  });
  const hasFilters = Boolean(q.trim() || category || sort !== 'newest');
  const rawBusinessPhone = seller.business_address?.phone;
  const businessPhoneDigits =
    typeof rawBusinessPhone === 'string'
      ? rawBusinessPhone.replace(/[^0-9]/g, '').replace(/^00/, '')
      : '';
  const businessWhatsAppPhone =
    businessPhoneDigits.startsWith('251')
      ? businessPhoneDigits
      : businessPhoneDigits.startsWith('0') && businessPhoneDigits.length === 10
        ? `251${businessPhoneDigits.slice(1)}`
        : businessPhoneDigits.startsWith('9') && businessPhoneDigits.length === 9
          ? `251${businessPhoneDigits}`
          : businessPhoneDigits;

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <nav aria-label="Breadcrumb" className="text-sm text-muted">
          <Link href="/sellers" className="hover:text-accent">Makers</Link>
          <span aria-hidden="true"> / </span>
          <span className="text-ink">{seller.shop_name}</span>
        </nav>

        <header className="relative mt-6 grid gap-7 overflow-hidden rounded-[var(--radius)] border border-line bg-surface px-6 py-7 sm:px-8 sm:py-9 lg:grid-cols-[1fr_auto] lg:items-end">
          <div aria-hidden="true" className="pointer-events-none absolute inset-x-0 top-0 h-[3px] bg-gradient-to-r from-accent via-gold to-transparent" />
          <div className="flex flex-col gap-5 sm:flex-row sm:items-center">
            <span className="relative size-24 shrink-0 overflow-hidden rounded-full bg-accent-soft">
              {seller.logo_url ? (
                <Image src={seller.logo_url} alt={seller.shop_name} fill sizes="96px" className="object-cover" />
              ) : (
                <span className="grid h-full place-items-center font-display text-4xl text-accent">
                  {seller.shop_name.charAt(0).toUpperCase()}
                </span>
              )}
            </span>
            <div>
              <div className="mb-2 flex items-center gap-2">
                {seller.photo_url && (
                  <span className="relative size-7 overflow-hidden rounded-full border border-line bg-bg">
                    <Image src={seller.photo_url} alt={`${seller.name} profile`} fill sizes="28px" className="object-cover" />
                  </span>
                )}
                <span className="text-xs text-muted">By <span className="font-medium text-heading">{seller.name}</span></span>
              </div>
              <div className="flex flex-wrap items-center gap-2">
                <h1 className="font-display text-[30px] leading-tight tracking-tight text-heading sm:text-[38px]">
                  {seller.shop_name}
                </h1>
                {seller.is_verified && (
                  <span className="rounded-full bg-accent-soft px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-accent">
                    Verified seller
                  </span>
                )}
              </div>
              <p className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm text-muted">
                {seller.rating ? (
                  <span className="flex items-center gap-1">
                    <StarIcon className="size-3.5 text-gold" />
                    <span className="tnum font-medium text-ink">{Number(seller.rating).toFixed(1)}</span>
                  </span>
                ) : null}
                {seller.established_year && <span>Since {seller.established_year}</span>}
                <span>{products.length} {products.length === 1 ? 'piece' : 'pieces'}</span>
              </p>
            </div>
          </div>

          {seller.specialties && seller.specialties.length > 0 && (
            <div className="flex flex-wrap gap-2">
              {seller.specialties.slice(0, 4).map((specialty) => (
                <span
                  key={specialty}
                  className="rounded-full border border-line px-3 py-1.5 text-xs font-medium text-muted"
                >
                  {specialty}
                </span>
              ))}
            </div>
          )}
        </header>

        {seller.business_description && (
          <p className="mt-7 max-w-3xl text-[15px] leading-7 text-muted">
            {seller.business_description}
          </p>
        )}

        {businessPhoneDigits && (
          <section className="mt-6 flex flex-wrap items-center gap-3" aria-label="Contact shop">
            <a
              href={`tel:+${businessWhatsAppPhone}`}
              className="inline-flex min-h-10 items-center justify-center rounded-full border border-line px-5 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent"
            >
              Call shop
            </a>
            <a
              href={`https://wa.me/${businessWhatsAppPhone}`}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex min-h-10 items-center justify-center rounded-full bg-[#25D366] px-5 text-xs font-semibold text-white transition-opacity hover:opacity-90"
            >
              WhatsApp shop
            </a>
          </section>
        )}

        <section className="mt-9 sm:mt-10" aria-labelledby="shop-products">
          <div className="flex flex-wrap items-end justify-between gap-3">
            <div>
              <h2 id="shop-products" className="text-xs font-semibold uppercase tracking-[0.14em] text-heading">In this shop</h2>
              <p className="mt-1 text-[11px] text-muted">{filteredProducts.length} {filteredProducts.length === 1 ? 'product' : 'products'} shown</p>
            </div>
          </div>
          <form action={`/sellers/${seller.id}`} method="get" className="mt-3 grid gap-2 rounded-[var(--radius)] border border-line bg-surface p-2.5 sm:grid-cols-[minmax(0,1fr)_minmax(140px,0.65fr)_minmax(130px,0.55fr)_auto] sm:items-center">
            <input name="q" defaultValue={q} placeholder="Search this shop" aria-label="Search this shop" className="h-9 min-w-0 rounded-full border border-line bg-bg px-3.5 text-xs text-ink outline-none focus:border-accent" />
            <select name="category" defaultValue={category} aria-label="Filter by category" className="h-9 rounded-full border border-line bg-bg px-3 text-xs text-ink outline-none focus:border-accent">
              <option value="">All categories</option>
              {categories.map((item) => <option key={item} value={item}>{item}</option>)}
            </select>
            <select name="sort" defaultValue={sort} aria-label="Sort products" className="h-9 rounded-full border border-line bg-bg px-3 text-xs text-ink outline-none focus:border-accent">
              <option value="newest">Newest</option>
              <option value="rating">Top rated</option>
              <option value="price-low">Price: low to high</option>
              <option value="price-high">Price: high to low</option>
            </select>
            <button type="submit" className="h-9 rounded-full bg-accent px-4 text-[11px] font-semibold text-on-accent hover:bg-accent-hover">Apply</button>
          </form>
          {hasFilters && <div className="mt-2 flex justify-end"><Link href={`/sellers/${seller.id}`} className="text-[11px] font-semibold text-accent hover:underline">Clear filters</Link></div>}
          {products.length === 0 ? (
            <div className="mt-5 rounded-[var(--radius)] border border-dashed border-line p-10 text-center">
              <p className="font-display text-xl text-heading">{allProducts.length === 0 ? 'This shop is preparing its collection' : 'No products match your search'}</p>
              <p className="mt-2 text-sm text-muted">{allProducts.length === 0 ? 'Check back soon to discover new pieces.' : 'Try a different search or category.'}</p>
            </div>
          ) : (
            <ul className="mt-5 grid grid-cols-2 gap-x-4 gap-y-8 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5">
              {products.map((product) => <li key={product.id}><ProductTile product={product} /></li>)}
            </ul>
          )}
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
