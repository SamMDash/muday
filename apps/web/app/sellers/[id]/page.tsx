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

export default async function SellerPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [user, seller] = await Promise.all([getViewer(), getSeller(id)]);
  if (!seller) notFound();

  const products = await getSellerProducts(seller.id);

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

        <section className="mt-10" aria-labelledby="shop-products">
          <h2 id="shop-products" className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
            In this shop
          </h2>
          {products.length === 0 ? (
            <div className="mt-5 rounded-[var(--radius)] border border-dashed border-line p-10 text-center">
              <p className="text-sm text-muted">
                This maker hasn&apos;t listed anything yet. Check back soon.
              </p>
            </div>
          ) : (
            <ul className="mt-5 grid grid-cols-2 gap-x-4 gap-y-8 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5">
              {products.map((product) => (
                <li key={product.id}>
                  <ProductTile product={product} />
                </li>
              ))}
            </ul>
          )}
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
