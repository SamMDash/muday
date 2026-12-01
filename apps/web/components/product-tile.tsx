import Image from 'next/image';
import Link from 'next/link';
import { money, prettify } from '@/lib/catalogue';
import { productHref, productImage, type ProductCard } from '@/lib/data/products';
import { StarIcon } from '@/components/icons';
import { WishlistButton } from '@/components/wishlist-button';

export function ProductTile({ product }: { product: ProductCard }) {
  const image = productImage(product);
  const onSale = product.is_on_sale || (product.discount ?? 0) > 0;

  return (
    <div className="group block">
      <div className="relative overflow-hidden rounded-[var(--radius)] bg-surface-variant">
        <Link href={productHref(product)} aria-label={product.name} className="block">
          <div className="relative aspect-[4/5]">
            {image ? (
              <Image
                src={image}
                alt={product.name}
                fill
                sizes="(max-width: 640px) 50vw, (max-width: 1024px) 33vw, 25vw"
                className="object-cover transition-transform duration-500 ease-[var(--ease-out)] group-hover:scale-[1.04]"
              />
            ) : (
              <div className="grid h-full place-items-center px-4 text-center text-xs text-muted-2">
                No image
              </div>
            )}
          </div>

          {onSale && (
            <span className="absolute left-3 top-3 rounded-full bg-brand-red px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-white">
              Sale
            </span>
          )}
          {!onSale && product.is_new_arrival && (
            <span className="absolute left-3 top-3 rounded-full bg-surface/90 px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-ink backdrop-blur">
              New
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
      </div>

      <Link href={productHref(product)} className="mt-3 block space-y-1">
        {product.category && (
          <p className="text-[11px] uppercase tracking-[0.12em] text-muted-2">
            {prettify(product.category)}
          </p>
        )}
        <h3 className="font-sans text-[15px] font-medium leading-snug tracking-normal text-ink group-hover:text-accent">
          {product.name}
        </h3>
        <div className="flex items-center gap-2">
          <p className="tnum text-sm font-semibold text-heading">
            {money(product.price, product.currency)}
          </p>
          {product.rating ? (
            <span className="flex items-center gap-1 text-xs text-muted-2">
              <StarIcon className="size-3 text-gold" />
              <span className="tnum">{product.rating.toFixed(1)}</span>
              {product.num_reviews ? <span>({product.num_reviews})</span> : null}
            </span>
          ) : null}
        </div>
      </Link>
    </div>
  );
}
