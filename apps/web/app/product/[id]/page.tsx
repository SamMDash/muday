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
import { ArrowIcon, StarIcon } from '@/components/icons';

type Params = Promise<{ id: string }>;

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

export default async function ProductPage({ params }: { params: Params }) {
  const { id } = await params;
  const product = await getProduct(id);
  if (!product) notFound();

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  const related = await getRelatedProducts(product, 4);
  const images = (product.images ?? []).filter(Boolean);
  const cover = productImage(product);
  const gallery = cover && !images.includes(cover) ? [cover, ...images] : images;
  const inStock = (product.count_in_stock ?? 0) > 0;
  const onSale = product.is_on_sale || (product.discount ?? 0) > 0;

  const specs: Array<[string, string]> = [
    ['Craft', prettify(product.brand)],
    ['Style', prettify(product.category)],
    ['Material', prettify(product.material)],
    ['Maker', product.manufacturer ?? ''],
    ['Reference', product.sku ?? ''],
  ].filter(([, value]) => Boolean(value)) as Array<[string, string]>;

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main">
        <div className="container-page py-5">
          <nav aria-label="Breadcrumb" className="flex flex-wrap items-center gap-2 text-xs text-muted-2">
            <Link href="/" className="hover:text-accent">Home</Link>
            <span aria-hidden>/</span>
            <Link href="/products" className="hover:text-accent">Products</Link>
            {product.brand && (
              <>
                <span aria-hidden>/</span>
                <span>{prettify(product.brand)}</span>
              </>
            )}
            <span aria-hidden>/</span>
            <span className="text-ink">{product.name}</span>
          </nav>
        </div>

        <div className="container-page grid gap-10 pb-14 lg:grid-cols-[1.15fr_1fr] lg:gap-16 lg:pb-20">
          <ProductGallery images={gallery} name={product.name} />

          <div className="lg:sticky lg:top-36 lg:self-start">
            {product.brand && (
              <p className="text-[11px] font-semibold uppercase tracking-[0.16em] text-accent">
                {prettify(product.brand)}
              </p>
            )}
            <h1 className="mt-3 font-display text-[30px] leading-[1.12] tracking-tight text-heading sm:text-[38px]">
              {product.name}
            </h1>

            {product.rating ? (
              <p className="mt-3 flex items-center gap-1.5 text-sm text-muted">
                <StarIcon className="size-4 text-gold" />
                <span className="tnum font-medium text-ink">{product.rating.toFixed(1)}</span>
                <span className="tnum">({product.num_reviews ?? 0} reviews)</span>
              </p>
            ) : null}

            <div className="mt-5 flex flex-wrap items-baseline gap-3">
              <p className="tnum font-display text-[30px] leading-none text-heading">
                {money(product.price, product.currency)}
              </p>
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
                  : 'In stock, ships in 48h'
                : 'Out of stock'}
            </p>

            <div className="mt-7 border-t border-line-light pt-7">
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

            {product.description && (
              <section className="mt-8 border-t border-line-light pt-7">
                <h2 className="font-sans text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                  About this piece
                </h2>
                <p className="mt-3 whitespace-pre-line text-[15px] leading-relaxed text-muted">
                  {product.description}
                </p>
              </section>
            )}

            {specs.length > 0 && (
              <section className="mt-8 border-t border-line-light pt-7">
                <h2 className="font-sans text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
                  Details
                </h2>
                <dl className="mt-3 divide-y divide-line-light text-sm">
                  {specs.map(([label, value]) => (
                    <div key={label} className="flex justify-between gap-6 py-2.5">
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

            <div className="mt-8 rounded-[var(--radius)] bg-surface-variant p-4 text-xs leading-relaxed text-muted">
              Free delivery in Addis Ababa on orders over 3,000 ETB · 14-day
              returns · secure Stripe checkout.
            </div>
          </div>
        </div>

        {related.length > 0 && (
          <section className="border-t border-line-light bg-surface py-14 lg:py-16">
            <div className="container-page">
              <div className="mb-8 flex items-end justify-between gap-4">
                <h2 className="font-display text-[26px] leading-tight tracking-tight text-heading sm:text-[30px]">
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
      </main>
      <SiteFooter />
    </>
  );
}
