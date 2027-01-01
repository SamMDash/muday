import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { money, prettify } from '@/lib/catalogue';
import {
  getProduct,
  getRelatedProducts,
  productHref,
  productImage,
} from '@/lib/data/products';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ProductGallery } from '@/components/product-gallery';
import { AddToCart } from '@/components/add-to-cart';
import { ProductTile } from '@/components/product-tile';
import { WishlistButton } from '@/components/wishlist-button';
import { ShareButton } from '@/components/share-button';
import { RecentlyViewed } from '@/components/recently-viewed';
import { ReviewsSection } from '@/components/reviews-section';
import { getProductReviews } from '@/lib/data/reviews';
import { getSeller } from '@/lib/data/sellers';
import { ArrowIcon, StarIcon } from '@/components/icons';

type Params = Promise<{ id: string }>;
type Search = Promise<{ reviewed?: string; reviewError?: string }>;

export const revalidate = 120;

export async function generateMetadata({ params }: { params: Params }): Promise<Metadata> {
  const { id } = await params;
  const product = await getProduct(id);
  if (!product) return { title: 'Product not found' };
  return {
    title: product.name,
    description: product.description?.slice(0, 155) ?? undefined,
    openGraph: { title: product.name, images: productImage(product) ?? undefined },
  };
}

export default async function ProductPage({
  params,
  searchParams,
}: {
  params: Params;
  searchParams: Search;
}) {
  const { id } = await params;
  const { reviewed, reviewError } = await searchParams;
  const product = await getProduct(id);
  if (!product) notFound();

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  const related = await getRelatedProducts(product, 4);
  const reviews = await getProductReviews(product.id);
  const seller = product.seller_id ? await getSeller(product.seller_id) : null;
  const images = (product.images ?? []).filter(Boolean);
  const cover = productImage(product);
  const gallery = cover && !images.includes(cover) ? [cover, ...images] : images;
  const inStock =
    product.availability_status === 'available'
      ? product.count_in_stock !== 0
      : product.availability_status === 'limited'
        ? (product.count_in_stock ?? 0) > 0
        : product.availability_status
          ? false
          : product.count_in_stock == null || product.count_in_stock > 0;
  const onSale = product.is_on_sale || (product.discount ?? 0) > 0;
  const rawSellerPhone = seller?.business_address?.phone;
  const sellerPhoneDigits =
    typeof rawSellerPhone === 'string'
      ? rawSellerPhone.replace(/[^0-9]/g, '').replace(/^00/, '')
      : '';
  const sellerWhatsAppPhone =
    sellerPhoneDigits.startsWith('251')
      ? sellerPhoneDigits
      : sellerPhoneDigits.startsWith('0') && sellerPhoneDigits.length === 10
        ? `251${sellerPhoneDigits.slice(1)}`
        : sellerPhoneDigits.startsWith('9') && sellerPhoneDigits.length === 9
          ? `251${sellerPhoneDigits}`
          : sellerPhoneDigits;

  const specs: Array<[string, string]> = [
    ['Category', prettify(product.main_category ?? product.brand)],
    ['Subcategory', prettify(product.subcategory ?? product.category)],
    ['Brand', product.product_brand ?? ''],
    ['Material', prettify(product.material)],
    ['SKU', product.sku ?? ''],
  ].filter(([, value]) => Boolean(value)) as Array<[string, string]>;

  const structuredData = {
    '@context': 'https://schema.org',
    '@type': 'Product',
    name: product.name,
    description: product.description ?? undefined,
    image: gallery.slice(0, 4),
    sku: product.sku ?? product.id,
    ...(product.product_brand ? { brand: { '@type': 'Brand', name: product.product_brand } } : {}),
    ...(product.rating && product.num_reviews
      ? {
          aggregateRating: {
            '@type': 'AggregateRating',
            ratingValue: Number(product.rating.toFixed(1)),
            reviewCount: product.num_reviews,
          },
        }
      : {}),
    offers: {
      '@type': 'Offer',
      priceCurrency: product.currency ?? 'ETB',
      price: Number(product.price),
      availability: inStock
        ? 'https://schema.org/InStock'
        : 'https://schema.org/OutOfStock',
      url: `/product/${product.slug ?? product.id}`,
    },
  };

  return (
    <>
      <script
        type="application/ld+json"
        // Structured data mirrors the visible page content.
        dangerouslySetInnerHTML={{
          __html: JSON.stringify(structuredData).replace(/</g, '\\u003c'),
        }}
      />
      <SiteHeader userEmail={user?.email} />
      <main id="main" className="product-detail-page">
        <div className="container-page product-detail-breadcrumb py-4">
          <nav aria-label="Breadcrumb" className="flex flex-wrap items-center gap-2 text-xs text-muted-2">
            <Link href="/" className="hover:text-accent">Home</Link>
            <span aria-hidden>/</span>
            <Link href="/products" className="hover:text-accent">Products</Link>
            {(product.main_category ?? product.brand) && (
              <>
                <span aria-hidden>/</span>
                <span>{prettify(product.main_category ?? product.brand)}</span>
              </>
            )}
            <span aria-hidden>/</span>
            <span className="text-ink">{product.name}</span>
          </nav>
        </div>

        <div className="container-page product-detail-layout grid gap-7 pb-10 lg:grid-cols-[1.12fr_0.88fr] lg:gap-10 lg:pb-14">
          <ProductGallery images={gallery} name={product.name} />

          <div className="product-detail-panel lg:sticky lg:top-28 lg:self-start">
            {seller && (
              <Link href={`/sellers/${seller.id}`}
                className="mb-4 flex items-center gap-3 border-b border-line-light pb-4 transition-colors hover:opacity-80">
                <span className="relative size-10 shrink-0 overflow-hidden rounded-full bg-accent-soft ring-1 ring-line">
                  {seller.photo_url ? (
                    <Image src={seller.photo_url} alt={seller.name} fill sizes="40px" className="object-cover" />
                  ) : (
                    <span className="grid h-full place-items-center font-display text-base text-accent">
                      {seller.name.charAt(0).toUpperCase()}
                    </span>
                  )}
                </span>
                <span className="min-w-0 flex-1">
                  <span className="flex flex-wrap items-center gap-1.5 text-[13px] font-semibold text-heading">
                    {seller.name}
                    {seller.is_verified && <span className="rounded-full bg-accent-soft px-2 py-0.5 text-[9px] font-semibold uppercase tracking-wide text-accent">Verified</span>}
                  </span>
                  <span className="mt-0.5 block truncate text-[11px] text-muted">{seller.shop_name} · View shop</span>
                </span>
                <ArrowIcon className="size-3.5 text-muted" />
              </Link>
            )}
            {sellerPhoneDigits && (
              <div className="mb-5 flex flex-wrap gap-2" aria-label="Contact seller">
                <a
                  href={`tel:+${sellerWhatsAppPhone}`}
                  className="inline-flex min-h-10 items-center justify-center rounded-full border border-line px-4 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent"
                >
                  Call seller
                </a>
                <a
                  href={`https://wa.me/${sellerWhatsAppPhone}?text=${encodeURIComponent(`Hello, I am interested in ${product.name} on MUDAY.`)}`}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex min-h-10 items-center justify-center rounded-full bg-[#25D366] px-4 text-xs font-semibold text-white transition-opacity hover:opacity-90"
                >
                  WhatsApp seller
                </a>
              </div>
            )}
            {product.brand && (
              <p className="product-detail-brand text-[11px] font-semibold uppercase tracking-[0.16em] text-accent">
                {prettify(product.brand)}
              </p>
            )}
            <h1 className="product-detail-title mt-2 font-display text-[26px] leading-[1.14] tracking-tight text-heading sm:text-[32px]">
              {product.name}
            </h1>

            {product.rating && product.num_reviews ? (
              <p className="mt-2 flex items-center gap-1.5 text-xs text-muted">
                <StarIcon className="size-4 text-gold" />
                <span className="tnum font-medium text-ink">{product.rating.toFixed(1)}</span>
                <span className="tnum">({product.num_reviews ?? 0} reviews)</span>
              </p>
            ) : null}

            <div className="mt-4 flex flex-wrap items-baseline gap-3">
              <p className="product-detail-price tnum font-display text-[27px] leading-none text-heading">
                {money(product.price, product.currency)}
              </p>
              {product.pricing_strategy === 'negotiable' && <span className="rounded-full bg-accent-soft px-2.5 py-1 text-xs font-semibold text-accent">Negotiable</span>}
              {onSale && product.discount ? (
                <span className="tnum rounded-full bg-danger-soft px-2.5 py-1 text-xs font-semibold text-danger">
                  −{product.discount}% this week
                </span>
              ) : null}
            </div>

            <p
              className={`mt-3 inline-flex items-center gap-2 text-sm ${inStock ? 'text-success' : 'text-danger'}`}
            >
              <span className={`size-2 rounded-full ${inStock ? 'bg-success' : 'bg-danger'}`} />
              {inStock
                ? product.count_in_stock && product.count_in_stock <= 5
                  ? `Only ${product.count_in_stock} left`
                  : 'In stock'
                : 'Out of stock'}
            </p>

            <div className="product-detail-purchase mt-5 border-t border-line-light pt-5">
              <div className="flex flex-wrap items-center gap-3">
                <div className="min-w-[200px] flex-1">
                  <AddToCart
                    id={product.id}
                    name={product.name}
                    href={productHref(product)}
                    price={Number(product.price)}
                    currency={product.currency ?? 'ETB'}
                    image={cover}
                    inStock={inStock}
                    stockCount={product.count_in_stock}
                  />
                </div>
                <ShareButton title={product.name} />
                <WishlistButton
                  variant="inline"
                  id={product.id}
                  name={product.name}
                  href={productHref(product)}
                  price={Number(product.price)}
                  currency={product.currency ?? 'ETB'}
                  image={cover}
                />
              </div>
            </div>

            {product.description && (
              <section className="mt-6 border-t border-line-light pt-5">
                <h2 className="font-sans text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                  About this piece
                </h2>
                <p className="mt-3 whitespace-pre-line text-[14px] leading-[1.7] text-muted">
                  {product.description}
                </p>
              </section>
            )}

            {specs.length > 0 && (
              <section className="mt-8 border-t border-line-light pt-7">
                <h2 className="font-sans text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                  Details
                </h2>
                <dl className="mt-2 divide-y divide-line-light text-[13px]">
                  {specs.map(([label, value]) => (
                    <div key={label} className="flex justify-between gap-6 py-2">
                      <dt className="text-muted">{label}</dt>
                      <dd className="text-right font-medium text-ink">{value}</dd>
                    </div>
                  ))}
                </dl>
              </section>
            )}

            {product.care_instructions && product.care_instructions.length > 0 && (
              <section className="mt-8 border-t border-line-light pt-7">
                <h2 className="font-sans text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                  Care
                </h2>
                <ul className="mt-3 space-y-2 text-sm text-muted">
                  {product.care_instructions.map((line) => (
                    <li key={line} className="flex gap-2.5">
                      <span className="mt-1.5 size-1.5 shrink-0 rounded-full bg-accent" />
                      {line}
                    </li>
                  ))}
                </ul>
              </section>
            )}



            <p className="mt-4 text-xs text-muted">
              Not sure of your size?{' '}
              <Link href="/size-guide" className="font-semibold text-accent hover:underline">
                Read the size guide
              </Link>
              .
            </p>
          </div>
        </div>

        {related.length > 0 && (
          <section className="border-t border-line-light bg-surface py-10 lg:py-12">
            <div className="container-page">
              <div className="mb-6 flex items-end justify-between gap-4">
                <h2 className="font-display text-[23px] leading-tight tracking-tight text-heading sm:text-[27px]">
                  More from this craft
                </h2>
                <Link
                  href="/products"
                  className="inline-flex items-center gap-1.5 text-sm font-medium text-accent hover:text-accent-hover"
                >
                  See all <ArrowIcon className="size-3.5" />
                </Link>
              </div>
              <ul className="grid grid-cols-2 gap-x-4 gap-y-8 md:grid-cols-3 lg:grid-cols-4 lg:gap-x-5">
                {related.map((item) => (
                  <li key={item.id}>
                    <ProductTile product={item} />
                  </li>
                ))}
              </ul>
            </div>
          </section>
        )}

        <RecentlyViewed
          current={{
            id: product.id,
            name: product.name,
            href: productHref(product),
            price: Number(product.price),
            currency: product.currency ?? 'ETB',
            image: cover,
          }}
        />

        <ReviewsSection
          reviews={reviews}
          productId={product.id}
          slug={product.slug ?? product.id}
          viewerEmail={user?.email ?? null}
          reviewed={Boolean(reviewed)}
          error={reviewError}
          compact
        />
      </main>
      <SiteFooter />
    </>
  );
}
