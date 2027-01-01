import Image from 'next/image';
import Link from 'next/link';
import { money, prettify } from '@/lib/catalogue';
import { productHref, productImage, type ProductCard } from '@/lib/data/products';
import { StarIcon } from '@/components/icons';
import { WishlistButton } from '@/components/wishlist-button';

export function ProductTile({ product, tall = false }: { product: ProductCard; tall?: boolean }) {
  const image = productImage(product);
  const onSale = product.is_on_sale || (product.discount ?? 0) > 0;
  const outOfStock = product.count_in_stock !== null && product.count_in_stock <= 0;

  return (
    <article className="product-tile group min-w-0">
      <div className="product-tile__media relative overflow-hidden rounded-[var(--radius-lg)]">
        <Link
          href={productHref(product)}
          aria-label={product.name}
          className="block rounded-[var(--radius-lg)] focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-accent"
        >
          <div className={`relative overflow-hidden bg-surface-variant ${tall ? "aspect-[8/15]" : "aspect-[4/5]"}`}>
            {image ? (
              <Image
                src={image}
                alt={product.name}
                fill
                sizes="(max-width: 640px) 50vw, (max-width: 1024px) 33vw, 25vw"
                className="object-cover transition-transform duration-700 ease-[var(--ease-out)] group-hover:scale-[1.045]"
              />
            ) : (
              <div className="grid h-full place-items-center bg-[linear-gradient(145deg,var(--surface-variant),var(--surface))] px-4 text-center">
                <span className="font-display text-lg text-muted-2">MUDAY</span>
              </div>
            )}
            {outOfStock && (
              <span className="absolute inset-0 grid place-items-center bg-[rgba(33,28,24,0.42)]">
                <span className="rounded-full border border-white/45 bg-[rgba(33,28,24,0.72)] px-4 py-2 text-[10px] font-semibold uppercase tracking-[0.16em] text-white backdrop-blur">
                  Currently unavailable
                </span>
              </span>
            )}
          </div>
          {onSale && (
            <span className="product-tile__tag product-tile__tag--sale absolute left-3 top-3">
              Special price
            </span>
          )}
          {!onSale && product.is_new_arrival && (
            <span className="product-tile__tag absolute left-3 top-3">
              New arrival
            </span>
          )}
        </Link>

        <div className="absolute right-3 top-3">
          <WishlistButton
            id={product.id}
            name={product.name}
            href={productHref(product)}
            price={Number(product.price)}
            currency={product.currency ?? 'ETB'}
            image={image}
          />
        </div>
        <Link
          href={productHref(product)}
          className="product-tile__quick-view absolute inset-x-3 bottom-3 hidden min-h-10 items-center justify-center rounded-full border border-white/55 bg-[rgba(255,252,247,0.9)] px-4 text-xs font-semibold text-[#2b211a] opacity-0 shadow-sm backdrop-blur-md transition-all duration-300 group-hover:translate-y-0 group-hover:opacity-100 focus-visible:translate-y-0 focus-visible:opacity-100 sm:flex"
        >
          View piece
        </Link>
      </div>

      <Link href={productHref(product)} className="mt-3 block space-y-1.5 rounded-sm focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-accent">
        {(product.subcategory ?? product.category) && (
          <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-muted-2">
            {prettify(product.subcategory ?? product.category)}
          </p>
        )}
        <h3 className="line-clamp-2 font-sans text-[14px] font-medium leading-snug tracking-normal text-ink transition-colors group-hover:text-accent sm:text-[15px]">
          {product.name}
        </h3>
        <div className="flex min-h-6 flex-wrap items-center gap-x-2 gap-y-1">
          <p className="tnum text-sm font-semibold text-heading">
            {money(product.price, product.currency)}
          </p>
          {product.pricing_strategy === 'negotiable' && <span className="rounded-full bg-accent-soft px-2 py-0.5 text-[10px] font-semibold text-accent">Negotiable</span>}
          {product.rating ? (
            <span className="flex items-center gap-1 text-[11px] text-muted-2">
              <StarIcon className="size-3 text-gold" />
              <span className="tnum font-medium">{product.rating.toFixed(1)}</span>
              {product.num_reviews ? <span>({product.num_reviews})</span> : null}
            </span>
          ) : null}
        </div>
        {product.count_in_stock !== null && product.count_in_stock > 0 && product.count_in_stock <= 3 && (
          <p className="text-[10px] font-medium tracking-wide text-copper">
            Only {product.count_in_stock} left
          </p>
        )}
      </Link>
    </article>
  );
}
